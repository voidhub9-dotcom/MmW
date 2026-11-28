# Entitlements and Apple Developer setup

## Summary

| Entitlement / capability | Target(s) | Why | Free Apple ID? |
|---|---|---|---|
| `com.apple.developer.networking.networkextension` = `packet-tunnel-provider` | RocketProxy, RocketProxyTunnel | Install a VPN configuration and run the packet tunnel extension that hosts the proxy and sets the system HTTP/HTTPS proxy. | **No**, needs the paid Apple Developer Program |
| `com.apple.security.application-groups` = `group.$(ROCKET_BUNDLE_PREFIX).rocketproxy` | RocketProxy, RocketProxyTunnel | Shared container (profiles, traffic log, auto-bypass list) and shared keychain access group (CA key) between the app and the extension. | **No** |
| *(none)* | RocketProxyLite | In-app proxy only; data in the app's own container. | Yes |

The entitlements files are `App/RocketProxy.entitlements` and `PacketTunnel/PacketTunnel.entitlements`.
Both use `$(ROCKET_APP_GROUP)`, which `Config/Signing.xcconfig` defines.

No other entitlements are used. In particular:

- **No `keychain-access-groups` entry is needed.** On iOS an App Group identifier also works as a keychain access group, and `CertificateAuthority` uses the App Group for `kSecAttrAccessGroup`.
- **No `content-filter-provider`, `app-proxy-provider` or `dns-proxy` entitlement.** These require supervised devices or MDM, and RocketProxy does not use them.
- **No special request to Apple is needed.** Since 2016 the `packet-tunnel-provider` value has been available to every paid developer account through the Network Extensions capability.

## Automatic signing (recommended)

1. Set `DEVELOPMENT_TEAM` and `ROCKET_BUNDLE_PREFIX` in `Config/Signing.xcconfig`.
2. Open the project, select the **RocketProxy** target › Signing & Capabilities, and check that *Automatically manage signing* is on and the team is shown.
3. Do the same for the **RocketProxyTunnel** target.
4. Build to a connected device. Xcode creates both App IDs with the Network Extensions and App Groups capabilities, registers the App Group and makes development profiles.

If Xcode shows "Provisioning profile doesn't include the com.apple.developer.networking.networkextension entitlement", open the capability list for that target, remove and re-add **Network Extensions** (with *Packet Tunnel* ticked) and **App Groups** (with your group ticked).

## Manual setup (developer.apple.com)

1. **Identifiers › App Groups › +**: `group.com.yourname.rocketproxy`.
2. **Identifiers › App IDs › +** `com.yourname.rocketproxy`. Enable *App Groups* (assign the group) and *Network Extensions*.
3. **Identifiers › App IDs › +** `com.yourname.rocketproxy.tunnel`. Enable the same two capabilities.
4. **Profiles**: create an iOS App Development profile for each App ID, including your device and certificate.
5. In Xcode, turn off automatic signing for both targets and select the profiles.

## Distribution

- **Your own devices**: development signing as above.
- **TestFlight / App Store**: possible with a paid account. App Review looks closely at VPN and certificate apps. Expect to explain that the VPN configuration only hosts an on-device debugging proxy and routes no traffic off the device, and that a privacy policy is needed for VPN apps. The protected-host policy and the lack of modification features help here.
- **Ad Hoc / Enterprise**: works the same way as development signing with the corresponding profiles.

## Checking a signed build

```sh
codesign -d --entitlements :- "Build/Products/Debug-iphoneos/RocketProxy.app"
codesign -d --entitlements :- "Build/Products/Debug-iphoneos/RocketProxy.app/PlugIns/RocketProxyTunnel.appex"
```

Both should list `packet-tunnel-provider` and your App Group.
