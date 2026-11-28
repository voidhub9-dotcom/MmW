# RocketProxy

A free, open-source (MIT) HTTP/HTTPS debugging proxy for iPhone, written in Swift and SwiftUI.
You use it to inspect traffic from apps and APIs that you own or are authorised to test.
It runs entirely on the device: it has no server, no account, no analytics and no telemetry.

RocketProxy is inspired by the idea of on-device proxy tools such as Shadowrocket. It is an
independent project with its own code and design and is not affiliated with any other app.

| | |
|---|---|
| Platform | iPhone, iOS 17+ |
| Language | Swift 5 language mode, SwiftUI, Network.framework, NetworkExtension, Security |
| Dependencies | None (no third-party packages) |
| License | MIT |

## Features

- **Local HTTP/HTTPS proxy** on Network.framework (HTTP/1.1, keep-alive, chunked, `Expect: 100-continue`, WebSocket/Upgrade pass-through).
- **System-wide capture** through a packet tunnel extension that sets the iOS system HTTP/HTTPS proxy to `127.0.0.1`. No packets are routed anywhere.
- **In-app mode** that needs no entitlement (Lite build), for the Simulator, other devices on your LAN, or short sessions.
- **HTTPS decryption only for hosts you allow-list.** The decryption is signed by a CA generated on the device (P-256, the key stays in the keychain and is never exported).
- **Protected hosts are never decrypted**, whatever the settings: Apple/App Store/iCloud, Google Play billing and Google Pay, and payment processors (Stripe, PayPal, Braintree, Adyen, Klarna, RevenueCat and others). See `BuiltInPolicy` in `Shared/Core/HostRules.swift`.
- **No pinning bypass.** If a client rejects the certificate, RocketProxy records why, puts the host on an auto-bypass list and relays that host untouched from then on.
- **Inspection only.** Requests and responses are never rewritten. The only changes are standard proxy hop-by-hop handling: the request line goes to origin-form, and `Proxy-Connection` and `Proxy-Authorization` are dropped.
- **Request/response viewer**: headers, query parameters, JSON pretty-printing (key order preserved), raw text, hex and images, status codes, timestamps (ms) and a timing breakdown. Bodies compressed with gzip, deflate or brotli are decoded.
- **Search and filters**: free text plus `host:`, `method:`, `status:404`/`status:4xx`, `type:json` and `-exclude`. Filter chips for method, status class, kind and host.
- **HAR 1.2 export** of everything, of the filtered list, or of a single request. Also **Copy as cURL**.
- **Redaction on by default**: `Authorization`, cookies, API-key headers, and password/token-like fields in JSON, forms and query strings are masked *before* anything is written to disk.
- **Profiles**: port, decryption allow-list, bypass list, body capture limit, redaction, tunnel recording and LAN listening. Live reload while the proxy runs.
- **Certificate management**: generate, regenerate and delete the CA. A live trust check, Safari- and Files-based install, and step-by-step install and removal guides.
- **Dark interface**, start/stop control, connection status and statistics.

## What works where, and what needs Apple's permission or a Mac

| Capability | Needs |
|---|---|
| Building at all | **A Mac with Xcode 15 or later.** iOS apps cannot be built on Windows or Linux. The core library's tests run anywhere with `swift test`. |
| Lite build (in-app proxy, inspection, HTTPS decryption, HAR) | A free Apple ID ("Personal Team"). Free-team apps expire after **7 days** and must be reinstalled from Xcode. |
| Full build: system-wide capture while you use other apps | **Paid Apple Developer Program ($99/year).** The Network Extension `packet-tunnel-provider` entitlement and App Groups are not available to free teams. This is an Apple restriction that the code cannot work around. |
| Packet tunnel in the iOS Simulator | Not supported by Apple. Use the Lite scheme in the Simulator and point the Mac's proxy at it. |
| Decrypting HTTPS | You install the RocketProxy CA profile and enable full trust in Settings. iOS requires both steps from you. |
| Apps with certificate pinning, and some system daemons | Cannot be decrypted, by design. They are relayed encrypted. |
| HTTP/2 and HTTP/3 (QUIC) | Decrypted connections are negotiated down to HTTP/1.1 through ALPN. QUIC (UDP) does not use the HTTP proxy, so it is not captured. Most clients fall back to TCP when QUIC is unavailable, but RocketProxy does not block QUIC. |
| Apps that ignore the system proxy (custom sockets, some games, some SDKs) | Not captured. The proxy approach only sees clients that honour the system proxy settings. |

## Repository layout

```
RocketProxy.xcodeproj/          Xcode project (3 targets, 2 shared schemes)
Config/Signing.xcconfig         ← set your Team ID and bundle prefix here
App/                            SwiftUI app (shared by RocketProxy and RocketProxyLite)
  RocketProxyApp.swift          entry point, tab layout
  Support/ProxyController.swift tunnel manager + in-app engine + profiles
  Support/TrafficStore.swift    tails the traffic log, filtering, HAR export
  Support/Theme.swift           colours and shared views
  Views/                        Dashboard, Traffic list/detail, Certificate, Settings
  Info.plist, RocketProxy.entitlements, Assets.xcassets
PacketTunnel/                   NEPacketTunnelProvider extension
Shared/Core/                    Foundation-only logic: HTTP parser, chunked decoder, redaction,
                                host policy, X.509/DER builder, HAR/cURL export, traffic log
Shared/Platform/                Apple-only: Network.framework proxy engine, TLS interception,
                                keychain CA, Compression decoding, shared container
Tests/RocketCoreTests/          unit tests for Shared/Core (incl. OpenSSL-verified certificates)
Package.swift                   SwiftPM manifest for testing Shared/Core
scripts/generate_xcodeproj.py   regenerates the .xcodeproj after adding/removing files
docs/ENTITLEMENTS.md            entitlements and Apple Developer setup
docs/ARCHITECTURE.md            how the proxy, tunnel and CA work
TROUBLESHOOTING.md
```

Targets:

| Target | Bundle ID | Contents |
|---|---|---|
| `RocketProxy` | `$(ROCKET_BUNDLE_PREFIX).rocketproxy` | Full app. Embeds the tunnel extension. Needs a paid team. |
| `RocketProxyTunnel` | `$(ROCKET_BUNDLE_PREFIX).rocketproxy.tunnel` | Packet tunnel extension (built with `RocketProxy`). |
| `RocketProxyLite` | `$(ROCKET_BUNDLE_PREFIX).rocketproxy.lite` | Same app without the extension or entitlements (`ROCKETPROXY_LITE`). Works with a free team. |

## Build and install

### Requirements

- A Mac with **Xcode 15.0 or later** (CI builds with the Xcode on GitHub's `macos-15` image).
- An iPhone on iOS 17 or later, with **Developer Mode** enabled (Settings › Privacy & Security › Developer Mode). The option appears after the phone has been connected to Xcode once.
- An Apple ID added in Xcode › Settings › Accounts.

### 1. Configure signing

Edit `Config/Signing.xcconfig`:

```
DEVELOPMENT_TEAM = ABCDE12345          // your Team ID
ROCKET_BUNDLE_PREFIX = com.yourname     // any reverse-DNS prefix you control
```

Everything else is derived from those values: bundle IDs, the App Group `group.com.yourname.rocketproxy`, and the keychain group.

### 2a. Full build (paid Apple Developer Program)

1. Open `RocketProxy.xcodeproj` and select the **RocketProxy** scheme and your iPhone.
2. With automatic signing, Xcode registers the App IDs, the App Group and the Network Extension capability for both targets. If it does not, follow `docs/ENTITLEMENTS.md` to do it manually.
3. Press **Run** (⌘R).
4. In the app, tap the power button. iOS asks to **Add VPN Configurations**: tap Allow and enter your passcode. The status changes to *Running*, and a VPN indicator appears in the status bar.

From the command line:

```sh
xcodebuild -project RocketProxy.xcodeproj -scheme RocketProxy -configuration Release \
  -destination 'generic/platform=iOS' -allowProvisioningUpdates build
```

### 2b. Lite build (free Apple ID)

1. Select the **RocketProxyLite** scheme and your iPhone (or a Simulator), then Run.
2. The first time on a device, go to Settings › General › VPN & Device Management › *your Apple ID* › **Trust**.
3. The app runs in in-app mode only (see below). Reinstall from Xcode every 7 days.

### 3. Run the core tests

```sh
swift test            # macOS or Linux; the X.509 test uses /usr/bin/openssl if present
```

## Using RocketProxy

### Capture HTTP

1. Proxy tab › tap the power button.
2. Use the app or website you are testing. Requests appear in the **Traffic** tab within a fraction of a second.
3. HTTPS requests show up as **encrypted tunnels** (host, port, bytes, duration) until you set up decryption.

### Decrypt HTTPS for your own hosts

1. **Certificate** tab › *Generate CA Certificate*.
2. With the proxy running, tap *Install in Settings (via Safari)* and allow the download. Then Settings › *Profile Downloaded* › Install.
3. Settings › General › About › **Certificate Trust Settings** › enable full trust for *RocketProxy CA*.
4. The Certificate tab should now say **Installed and fully trusted**.
5. Settings › your profile › turn on **Decrypt HTTPS** and add your hosts to the **decryption allow-list**, for example `api.myapp.dev` or `*.staging.myapp.dev`.
6. New connections to those hosts are decrypted. Already-open connections stay tunnels until the app reconnects.

### In-app mode (Lite, Simulator, other devices)

iOS suspends an app in the background, so the in-app proxy only works while RocketProxy is on screen. That makes it useful for:

- **The Simulator**: run RocketProxyLite in the Simulator, start it, then set the Mac's HTTP and HTTPS proxy (System Settings › Network › Details › Proxies) to `127.0.0.1` and the profile's port. Simulator traffic goes through the Mac's network stack. Turn the Mac proxy off afterwards.
- **Another device on the same Wi-Fi**: enable *Listen on all interfaces* in the profile, start the proxy, then on the other device set Wi-Fi › HTTP Proxy › Manual to the iPhone's IP and port. To decrypt on that device, open `http://<iphone-ip>:<port>/` there and install the CA.

### Export

- Traffic tab › ⋯ › *Export All/Filtered as HAR*, or Settings › Data.
- In a request's detail view: ⋯ › *Copy as cURL* or *Export as HAR*.
- HAR files open in browser developer tools, Charles, Proxyman, Fiddler and similar tools.

## Security and privacy design

- **Local only.** Traffic is written to the App Group container (or the app container in Lite) as `Traffic/exchanges.jsonl` plus body files. Nothing is uploaded. The code makes no network requests of its own beyond the connections it proxies.
- **Least data.** Redaction is on by default and runs before anything is written. Bodies are capped (1 MB per message by default) and can be switched off. Compressed bodies that cannot be decoded are not stored while redaction is on, because they cannot be inspected for secrets.
- **CA key protection.** The key is generated in the keychain with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, so it is not exportable and not included in backups. The app never writes the private key to a file. *Delete CA From This Device* removes the key, the CA certificate, the leaf key and all leaf certificates.
- **Opt-in decryption.** Nothing is decrypted unless you turn on *Decrypt HTTPS* **and** the host matches your allow-list **and** it is not a protected host **and** the client trusts the CA.
- **Upstream TLS is validated normally.** RocketProxy never weakens server certificate checks on its side. An invalid server certificate produces a 502 with the reason.
- **No modification.** No rewrite, map-local, breakpoint or scripting features exist, so third-party payment, subscription, App Store and Google billing requests cannot be altered. Those hosts are not even decrypted.
- **LAN listening is off by default** and is only available in in-app mode. System mode always binds to `127.0.0.1`.

Remove the certificate when you are done: see the in-app guide or [TROUBLESHOOTING.md](TROUBLESHOOTING.md#removing-everything).

## Known limitations

- HTTP/1.1 parsing only. HTTP/2-only clients that refuse HTTP/1.1 fail the decrypted handshake and are then auto-bypassed.
- WebSocket frames after the 101 upgrade are relayed but not recorded.
- The traffic log stops growing at 64 MB until you clear it. The list shows the newest 5,000 entries.
- Leaf certificates are issued per host on first use (one keychain write, typically milliseconds). The first decrypted connection to a host is slightly slower.
- The proxy settings come from `NEPacketTunnelNetworkSettings.proxySettings` with `matchDomains = [""]`. This is the documented way to apply a tunnel's proxy to all domains, but each app decides whether to honour the system proxy.

## Contributing

Plain Swift, no dependencies. Keep `Shared/Core` Foundation-only and covered by `swift test`.
After adding or removing files, run `python3 scripts/generate_xcodeproj.py` and commit the regenerated project.
