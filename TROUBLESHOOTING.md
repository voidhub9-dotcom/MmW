# Troubleshooting

## Building

**"Signing for "RocketProxy" requires a development team"**
Set `DEVELOPMENT_TEAM` in `Config/Signing.xcconfig`, or choose a team under Signing & Capabilities for each target.

**"Personal development teams … do not support the Network Extensions capability" / "… App Groups"**
You are signing with a free Apple ID. Build the **RocketProxyLite** scheme instead, or join the paid Apple Developer Program. See `docs/ENTITLEMENTS.md`.

**"Failed to register bundle identifier" / "The app identifier cannot be registered"**
`com.example` belongs to someone else. Change `ROCKET_BUNDLE_PREFIX` to a prefix that is yours.

**"Provisioning profile doesn't include the …networkextension entitlement"**
Remove and re-add the *Network Extensions* capability (with Packet Tunnel ticked) on both the app and the tunnel targets, then build again. Xcode regenerates the profiles.

**Untrusted Developer on launch**
Settings › General › VPN & Device Management › your developer certificate › Trust.

**"Developer Mode disabled"**
Settings › Privacy & Security › Developer Mode › On, then restart the phone.

**Lite app stops opening after a week**
Free-team provisioning profiles expire after 7 days. Run it from Xcode again.

## Starting the proxy

**Tapping start does nothing, or it shows "iOS refused to save the VPN configuration"**
You denied the *Add VPN Configurations* prompt, or the build lacks the entitlement. Allow it, or remove the configuration in Settings › General › VPN & Device Management › VPN and try again.

**Status goes Starting → Stopped**
The extension failed during start. Common causes:
- The port is already in use: change it in the profile (1024–65535).
- The extension is not signed with the same App Group as the app: check with `codesign -d --entitlements :-` (see `docs/ENTITLEMENTS.md`).
- To see the extension's own log, open Console.app on a Mac, select the iPhone and filter for `RocketProxy`.

**In-app mode stops capturing when I switch apps**
This is expected: iOS suspends background apps. Use System (VPN profile) mode for device-wide capture, or follow the in-app use cases in the README.

**"Could not listen on port …"**
Another process (or a previous engine) still holds it. Pick another port or restart the app.

## No traffic shows up

- Check that the status bar shows the VPN indicator and that RocketProxy says *Running*.
- The app you are testing has to honour the system proxy. Clients built on `URLSession`/`WKWebView` generally do. Apps with their own network stacks, QUIC/HTTP3 and raw sockets do not.
- Hosts in the profile's **Bypass list** (and simple hostnames without a dot) skip the proxy on purpose.
- Some system services send traffic outside VPN proxy settings. That is iOS behaviour.
- Pull to refresh or reopen the Traffic tab. Make sure *Pause Live Updates* is off.
- The log stops at 64 MB: Settings › Data › Delete All Captured Traffic.

## HTTPS is not decrypted

Work through these in order. The Note shown on a tunnel entry names the reason.

1. **"HTTPS decryption is turned off"**: the profile's *Decrypt HTTPS* is off.
2. **"Host is not on the decryption allow-list"**: add the host (`api.example.com`) or a wildcard (`*.example.com`).
3. **"Protected host … never decrypted"**: by design for Apple, App Store, iCloud, billing and payment hosts. This cannot be changed in settings.
4. **"No RocketProxy CA has been generated"**: Certificate tab › Generate.
5. **"Client rejected the RocketProxy certificate"**: either
   - the CA is not fully trusted (Certificate tab shows *Not trusted yet*). Enable it in Settings › General › About › Certificate Trust Settings; or
   - the app pins certificates. RocketProxy will not bypass that. Use a debug build of your own app with pinning disabled for your test environment.
   After fixing trust, remove the host from Settings › Auto-bypassed Hosts so it is tried again.
6. Connections that were already open before you changed settings stay tunnels until the client reconnects. Force-quit and reopen the app under test.

**Safari shows "This connection is not private" for an allow-listed host**
The CA is installed but not fully trusted, or you regenerated the CA and the installed profile is the old one. Remove the old profile and install the current one (compare SHA-256 fingerprints in the Certificate tab and in Settings › Profile).

**Server certificate errors (502 "Could not connect …")**
RocketProxy validates upstream certificates like any client. A self-signed staging server is rejected. Use a certificate trusted by the device: installing your staging CA as a trusted profile also makes RocketProxy trust it.

**HTTP/2-only or gRPC clients fail on allow-listed hosts**
Decrypted connections only negotiate HTTP/1.1. Clients that refuse HTTP/1.1 fail the handshake and get auto-bypassed. Leave such hosts off the allow-list.

## Installing the certificate

**"Install in Settings" says to start the proxy first**
Safari downloads the certificate from the running proxy at `http://127.0.0.1:<port>/ca.cer`. Start the proxy, or use *Share or Save Certificate File* › Save to Files, then open the file in the Files app.

**Safari downloads a file instead of offering a profile**
Open it with Safari, not another browser. In Files, tap the `.cer` file and choose to install it, then Settings › *Profile Downloaded*.

**I cannot find the trust switch**
Settings › General › About › scroll to the bottom › Certificate Trust Settings. The switch only appears after the profile is installed.

## Exports

**HAR body text is base64**
Binary bodies are exported base64-encoded with `"encoding": "base64"`, as HAR 1.2 specifies.

**Values show `<redacted>`**
Redaction is on (the default). Turn it off in the profile only if you need raw credentials, and only on your own test accounts.

## Removing everything

1. Settings › General › About › Certificate Trust Settings › turn off *RocketProxy CA*.
2. Settings › General › VPN & Device Management › *RocketProxy CA* › Remove Profile.
3. RocketProxy › Certificate › Delete CA From This Device (deletes the private key).
4. RocketProxy › Settings › Remove VPN Configuration (or Settings › General › VPN & Device Management › VPN).
5. Delete the app. This deletes the shared container and the captured traffic.
