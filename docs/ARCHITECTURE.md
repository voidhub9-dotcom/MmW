# Architecture

```
 ┌──────────── RocketProxy.app ────────────┐        ┌────── RocketProxyTunnel.appex ──────┐
 │ SwiftUI views                           │        │ PacketTunnelProvider                │
 │ ProxyController ── NETunnelProvider-    │ start/ │  ├ ProxyEngine (NWListener          │
 │   │                Manager ─────────────┼───────▶│  │   127.0.0.1:<port>)              │
 │   │  sendProviderMessage(reload/stats/  │ msgs   │  ├ MITMManager (loopback TLS        │
 │   │                     clear)          │        │  │   listeners per host:port)       │
 │   └ in-app ProxyEngine (Lite/in-app)    │        │  ├ TrafficRecorder ─┐               │
 │ TrafficStore ◀── Darwin notification ───┼────────┼──────────────────┘ │               │
 │   └ TrafficLogReader (tail jsonl)       │        │  └ setTunnelNetworkSettings(       │
 │ CertificateAuthority (keychain)         │        │      proxySettings → 127.0.0.1)     │
 └───────────────┬─────────────────────────┘        └───────────────┬─────────────────────┘
                 │      App Group container + keychain access group │
                 └──────── configurations.json, auto-bypass.json, ───┘
                           Traffic/exchanges.jsonl, Traffic/Bodies/*,
                           CA key / CA cert / leaf key / leaf certs (keychain)
```

## Why a packet tunnel that routes nothing

iOS gives third-party apps one supported way to set a device-wide HTTP proxy: the proxy settings
of a VPN configuration. `NEPacketTunnelNetworkSettings.proxySettings` points HTTP and HTTPS at
`127.0.0.1:<port>`, `matchDomains = [""]` applies it to every domain, and `ipv4Settings` claims
**no routes**, so no IP packets enter the tunnel. The extension process stays alive while the
VPN is connected, and that is what hosts the proxy server. The extension's own outbound
connections are not subject to its tunnel.

## Request flow

1. A client honours the system proxy and connects to `127.0.0.1:<port>`.
2. `ClientSession.runPlainProxy` reads the request head (`StreamReader.readHead`, 64 KB limit) and parses it (`HTTPHeadParser`).
3. **Absolute-form request** (`GET http://host/path`): `forward()` opens or reuses an upstream `NWConnection`. It sends the head with the target rewritten to origin-form, streams the request body in a separate task (so `Expect: 100-continue` works), relays interim 1xx responses, then streams the response body unchanged according to its framing (`Content-Length`, chunked or close-delimited). A `BodyCapture` keeps a bounded, de-chunked copy of each body. A 101 Upgrade switches to a raw bidirectional pipe.
4. **CONNECT host:port**: `InterceptionPolicy.decide` checks, in order, the master switch, the protected-host list, the allow-list, auto-bypass, and whether a CA exists.
   - *Passthrough*: connect upstream, answer `200`, run a byte pipe, then record host, port, bytes and duration.
   - *Decrypt*: answer `200` and peek one byte. If it is a TLS handshake record (`0x16`), get or create a loopback `NWListener` with TLS options carrying that host's `SecIdentity`, open a loopback connection to it and splice the tunnel into it. Network.framework cannot start TLS on an already accepted socket, which is why the loopback hop exists. The listener's accepted connection is plaintext HTTP after the handshake and goes through the same `forward()` path, with an upstream `NWConnection` that uses TLS and default system certificate validation.
   - If the client aborts the handshake (an `NWError.tls` error), the host joins the auto-bypass list and is passed through from then on.
5. `ProxyEngine.record` hands the exchange to `TrafficRecorder`. The recorder decodes the Content-Encoding (Apple Compression: zlib for gzip/deflate, brotli), redacts, writes body files and appends one JSON line, then posts a Darwin notification.
6. The app's `TrafficStore` reads only the new bytes of `exchanges.jsonl` (offset tracking, partial-line buffering, truncation detection) and updates the list.

## Certificates

`Shared/Core/X509Builder.swift` is a small DER encoder that builds X.509 v3 certificates:

- **CA**: P-256, ecdsa-with-SHA256, valid 2 years, `basicConstraints CA:TRUE, pathlen:0` (critical), `keyUsage keyCertSign|cRLSign|digitalSignature` (critical), SKI.
- **Leaf**: P-256 (one shared leaf key), valid 1 year (inside Apple's 825-day limit), `CA:FALSE`, `keyUsage digitalSignature`, `EKU serverAuth`, `subjectAltName` (DNS name or IP), AKI. Issuer = the CA's subject DER, copied byte for byte from the CA certificate.

Signing goes through `SecKeyCreateSignature(.ecdsaSignatureMessageX962SHA256)`, so the private key never leaves the keychain. `Tests/RocketCoreTests/X509Tests.swift` builds the same structures, signs them with OpenSSL keys and checks them with `openssl verify -x509_strict -purpose sslserver -verify_hostname/-verify_ip`.

A leaf certificate becomes a `SecIdentity` by adding it to the keychain, where it pairs with the stored leaf key, and then querying `kSecClassIdentity`. The DER is compared to make sure the correct certificate was picked up. Leaf certificates are purged when the engine starts and reissued on demand.

The trust check (`isTrustedBySystem`) issues a throwaway leaf certificate in memory and evaluates it with `SecTrustEvaluateWithError` under an SSL policy. It succeeds only when the CA profile is installed **and** full trust is enabled.

## Files

| File | Role |
|---|---|
| `Shared/Core/HTTPMessage.swift` | header container, request/response head parsing, framing rules, keep-alive, URL/authority parsing |
| `Shared/Core/ChunkedDecoder.swift` | incremental chunked decoder that reports consumed bytes; `BodyCapture` |
| `Shared/Core/HostRules.swift` | host patterns, protected-host list, interception decision |
| `Shared/Core/Redactor.swift` | header/cookie/query/JSON/form redaction |
| `Shared/Core/BodyFormat.swift` | body classification, order-preserving JSON pretty printer, hex dump, gzip/zlib framing |
| `Shared/Core/X509Builder.swift` | DER encoder, X.509 builder, minimal certificate reader |
| `Shared/Core/HARExporter.swift` | HAR 1.2 export, cURL export |
| `Shared/Core/TrafficLog.swift` | recorder, incremental reader, profile and auto-bypass stores |
| `Shared/Core/Models.swift` | `ProxyConfiguration`, `ConfigurationSet`, `CapturedExchange`, `ProxyStatistics`, `TunnelCommand` |
| `Shared/Core/TrafficFilter.swift` | search syntax and filters |
| `Shared/Platform/AsyncConnection.swift` | async `NWConnection` wrapper, buffered reader, pipes and body relay |
| `Shared/Platform/ProxyEngine.swift` | listener, client sessions, forwarding, CONNECT, local pages, MITM listeners |
| `Shared/Platform/CertificateAuthority.swift` | keychain CA, leaf issuing, identities, trust check |
| `Shared/Platform/ContentDecoder.swift` | gzip/deflate/br decoding through the Compression framework |
| `Shared/Platform/SharedEnvironment.swift` | App Group paths, Darwin notifications, small concurrency helpers |
