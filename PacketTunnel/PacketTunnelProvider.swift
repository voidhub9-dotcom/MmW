import Foundation
import NetworkExtension
import os

/// Packet tunnel whose only job is to host the local proxy and point the system HTTP/HTTPS proxy
/// at it. No IP routes are claimed, so no packets are tunnelled: apps that use the system proxy
/// (URLSession, WKWebView, Safari and most networking libraries built on them) send their HTTP
/// traffic to 127.0.0.1:<port>; everything else keeps using the normal network.
final class PacketTunnelProvider: NEPacketTunnelProvider {
    private let log = Logger(subsystem: "RocketProxy", category: "tunnel")
    private var engine: ProxyEngine?
    private var certificateAuthority: CertificateAuthority?
    private var recorder: TrafficRecorder?

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let configuration = SharedEnvironment.configurationStore.load().active
        let ca = CertificateAuthority(accessGroup: SharedEnvironment.keychainAccessGroup)
        let recorder = TrafficRecorder(
            layout: SharedEnvironment.trafficLayout,
            decoder: { bytes, encoding, limit in ContentDecoder.decode(bytes, contentEncoding: encoding, outputLimit: limit) },
            onRecorded: { DarwinNotification.post(DarwinNotification.trafficUpdated) }
        )
        self.certificateAuthority = ca
        self.recorder = recorder

        Task {
            do {
                try await self.startEngine(configuration: configuration, ca: ca, recorder: recorder)
                try await self.applyNetworkSettings(configuration)
                self.log.info("RocketProxy tunnel started on port \(configuration.port)")
                completionHandler(nil)
            } catch {
                self.log.error("RocketProxy tunnel failed to start: \(error.localizedDescription, privacy: .public)")
                self.engine?.stop()
                self.engine = nil
                completionHandler(error)
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        log.info("RocketProxy tunnel stopping, reason \(reason.rawValue)")
        engine?.stop()
        engine = nil
        completionHandler()
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        guard let command = try? JSONDecoder().decode(TunnelCommand.self, from: messageData) else {
            completionHandler?(nil)
            return
        }
        switch command {
        case .statistics:
            let stats = engine?.statistics ?? ProxyStatistics()
            completionHandler?(try? JSONEncoder().encode(stats))
        case .clearTraffic:
            recorder?.clear()
            completionHandler?(Data("ok".utf8))
        case .reloadConfiguration:
            let configuration = SharedEnvironment.configurationStore.load().active
            Task {
                await self.reload(configuration)
                completionHandler?(Data("ok".utf8))
            }
        }
    }

    override func sleep(completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    override func wake() {}

    // MARK: - Private

    private func startEngine(configuration: ProxyConfiguration, ca: CertificateAuthority, recorder: TrafficRecorder) async throws {
        var config = configuration
        // The tunnel only ever listens on loopback; LAN listening is an in-app-mode option.
        config.listenOnAllInterfaces = false
        let engine = ProxyEngine(configuration: config, recorder: recorder, certificateAuthority: ca,
                                 autoBypassStore: SharedEnvironment.autoBypassStore)
        try await engine.start()
        self.engine = engine
    }

    private func applyNetworkSettings(_ configuration: ProxyConfiguration) async throws {
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        let ipv4 = NEIPv4Settings(addresses: ["198.18.0.1"], subnetMasks: ["255.255.255.255"])
        ipv4.includedRoutes = [] // claim no routes: packets keep flowing over the normal interface
        settings.ipv4Settings = ipv4
        settings.mtu = 1500

        let proxy = NEProxySettings()
        let server = NEProxyServer(address: "127.0.0.1", port: Int(configuration.port))
        proxy.httpEnabled = true
        proxy.httpServer = server
        proxy.httpsEnabled = true
        proxy.httpsServer = server
        proxy.excludeSimpleHostnames = true
        proxy.exceptionList = configuration.bypassHosts
        // An empty-string match domain applies the proxy to all hosts.
        proxy.matchDomains = [""]
        settings.proxySettings = proxy

        try await setTunnelNetworkSettings(settings)
    }

    private func reload(_ configuration: ProxyConfiguration) async {
        certificateAuthority?.invalidateCache()
        guard let engine else { return }
        var config = configuration
        config.listenOnAllInterfaces = false
        if config.port == engine.configuration.port {
            engine.updateConfiguration(config)
            try? await applyNetworkSettings(config) // bypass list may have changed
            return
        }
        // Port changed: rebind and re-point the system proxy.
        reasserting = true
        engine.stop()
        self.engine = nil
        do {
            if let ca = certificateAuthority, let recorder {
                try await startEngine(configuration: config, ca: ca, recorder: recorder)
                try await applyNetworkSettings(config)
            }
        } catch {
            log.error("Reload failed: \(error.localizedDescription, privacy: .public)")
            cancelTunnelWithError(error)
        }
        reasserting = false
    }
}
