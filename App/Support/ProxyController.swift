import Foundation
import SwiftUI
import UIKit
#if !ROCKETPROXY_LITE
import NetworkExtension
#endif

/// Owns proxy lifecycle in both modes and the profile list.
///
/// * Tunnel mode (full build): the proxy runs inside the packet tunnel extension and iOS points
///   its system HTTP/HTTPS proxy at it. Keeps running when RocketProxy is in the background.
/// * In-app mode (both builds): the proxy runs in this process. iOS suspends it shortly after the
///   app leaves the foreground, so it suits proxying other devices on the LAN, the Simulator, or
///   short sessions; device-wide capture needs tunnel mode.
@MainActor
final class ProxyController: ObservableObject {
    enum Mode: String, CaseIterable, Identifiable {
        case tunnel
        case inApp

        var id: String { rawValue }

        var title: String {
            switch self {
            case .tunnel: return "System (VPN profile)"
            case .inApp: return "In-app"
            }
        }
    }

    enum Status: Equatable {
        case stopped
        case starting
        case running
        case stopping
        case failed(String)

        var label: String {
            switch self {
            case .stopped: return "Stopped"
            case .starting: return "Starting…"
            case .running: return "Running"
            case .stopping: return "Stopping…"
            case .failed: return "Failed"
            }
        }

        var isActive: Bool { self == .running || self == .starting }
    }

    static var tunnelModeAvailable: Bool {
        #if ROCKETPROXY_LITE
        return false
        #else
        return true
        #endif
    }

    @Published private(set) var status: Status = .stopped
    @Published private(set) var statistics = ProxyStatistics()
    @Published private(set) var configurationSet: ConfigurationSet
    @Published private(set) var autoBypassedHosts: [String] = []
    @Published private(set) var lastError: String?
    @Published private(set) var runningPort: UInt16?
    @Published var mode: Mode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "rocketproxy.mode") }
    }

    let certificateAuthority = CertificateAuthority(accessGroup: SharedEnvironment.keychainAccessGroup)
    private let store = SharedEnvironment.configurationStore
    private let autoBypassStore = SharedEnvironment.autoBypassStore
    private var inAppEngine: ProxyEngine?
    private var inAppRecorder: TrafficRecorder?
    private var statsTimer: Timer?
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    #if !ROCKETPROXY_LITE
    private var manager: NETunnelProviderManager?
    private var statusObserver: NSObjectProtocol?
    #endif

    init() {
        configurationSet = SharedEnvironment.configurationStore.load()
        let saved = UserDefaults.standard.string(forKey: "rocketproxy.mode").flatMap(Mode.init(rawValue:))
        mode = Self.tunnelModeAvailable ? (saved ?? .tunnel) : .inApp
        autoBypassedHosts = autoBypassStore.load().sorted()
        try? store.save(configurationSet)
    }

    var activeConfiguration: ProxyConfiguration { configurationSet.active }

    // MARK: - Lifecycle

    func prepare() async {
        #if !ROCKETPROXY_LITE
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            if let existing = managers.first {
                attach(existing)
            }
        } catch {
            lastError = "Could not load the VPN configuration: \(error.localizedDescription)"
        }
        #endif
    }

    func toggle() async {
        if status.isActive || status == .stopping {
            await stop()
        } else {
            await start()
        }
    }

    func start() async {
        lastError = nil
        let errors = activeConfiguration.validationErrors
        guard errors.isEmpty else {
            status = .failed(errors.joined(separator: " "))
            return
        }
        status = .starting
        switch mode {
        case .inApp:
            await startInApp()
        case .tunnel:
            #if !ROCKETPROXY_LITE
            await startTunnel()
            #else
            await startInApp()
            #endif
        }
    }

    func stop() async {
        if let engine = inAppEngine {
            engine.stop()
            inAppEngine = nil
            runningPort = nil
            status = .stopped
            stopStatsTimer()
            endBackgroundTask()
        }
        #if !ROCKETPROXY_LITE
        if let manager, manager.connection.status != .disconnected, manager.connection.status != .invalid {
            status = .stopping
            manager.connection.stopVPNTunnel()
        }
        #endif
    }

    // MARK: - In-app mode

    private func startInApp() async {
        #if !ROCKETPROXY_LITE
        if let manager, manager.connection.status == .connected || manager.connection.status == .connecting {
            status = .failed("Stop the system proxy before starting in-app mode.")
            return
        }
        #endif
        let recorder = TrafficRecorder(
            layout: SharedEnvironment.trafficLayout,
            decoder: { bytes, encoding, limit in ContentDecoder.decode(bytes, contentEncoding: encoding, outputLimit: limit) },
            onRecorded: { DarwinNotification.post(DarwinNotification.trafficUpdated) }
        )
        let engine = ProxyEngine(configuration: activeConfiguration, recorder: recorder,
                                 certificateAuthority: certificateAuthority, autoBypassStore: autoBypassStore)
        do {
            let port = try await engine.start()
            inAppEngine = engine
            inAppRecorder = recorder
            runningPort = port
            status = .running
            startStatsTimer()
        } catch {
            engine.stop()
            status = .failed("Could not listen on port \(activeConfiguration.port): \(error.localizedDescription)")
        }
    }

    /// Keeps the in-app proxy alive briefly after the app is backgrounded (iOS allows ~30 s),
    /// e.g. while Safari downloads the CA certificate.
    func sceneDidEnterBackground() {
        guard inAppEngine != nil, backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "RocketProxy in-app proxy") { [weak self] in
            Task { @MainActor in self?.endBackgroundTask() }
        }
    }

    func sceneDidBecomeActive() {
        endBackgroundTask()
        Task { await refreshStatistics() }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    // MARK: - Tunnel mode

    #if !ROCKETPROXY_LITE
    private var tunnelBundleIdentifier: String {
        (Bundle.main.bundleIdentifier ?? "com.example.rocketproxy") + ".tunnel"
    }

    private func startTunnel() async {
        do {
            let manager = try await installedManager()
            try manager.connection.startVPNTunnel()
        } catch {
            status = .failed(Self.describeTunnelError(error))
        }
    }

    /// Creates or updates the VPN configuration. The first save shows iOS's "Add VPN
    /// Configurations" permission prompt.
    private func installedManager() async throws -> NETunnelProviderManager {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        let manager = managers.first ?? NETunnelProviderManager()
        let proto = (manager.protocolConfiguration as? NETunnelProviderProtocol) ?? NETunnelProviderProtocol()
        proto.providerBundleIdentifier = tunnelBundleIdentifier
        proto.serverAddress = "127.0.0.1 (on-device only)"
        proto.disconnectOnSleep = false
        manager.protocolConfiguration = proto
        manager.localizedDescription = "RocketProxy"
        manager.isEnabled = true
        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()
        attach(manager)
        return manager
    }

    private func attach(_ manager: NETunnelProviderManager) {
        self.manager = manager
        if let statusObserver { NotificationCenter.default.removeObserver(statusObserver) }
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: manager.connection, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.tunnelStatusChanged() }
        }
        tunnelStatusChanged()
    }

    private func tunnelStatusChanged() {
        guard let manager, inAppEngine == nil else { return }
        let previous = status
        switch manager.connection.status {
        case .connected, .reasserting:
            status = .running
            runningPort = activeConfiguration.port
            startStatsTimer()
        case .connecting:
            status = .starting
        case .disconnecting:
            status = .stopping
        case .disconnected, .invalid:
            runningPort = nil
            stopStatsTimer()
            if previous == .starting {
                status = .stopped
                Task { await self.fetchDisconnectError() }
            } else if case .failed = previous {
                // keep the failure visible
            } else {
                status = .stopped
            }
        @unknown default:
            status = .stopped
        }
    }

    private func fetchDisconnectError() async {
        guard let manager else { return }
        do {
            try await manager.connection.fetchLastDisconnectError()
        } catch {
            status = .failed(Self.describeTunnelError(error))
        }
    }

    private static func describeTunnelError(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == NEVPNErrorDomain, ns.code == NEVPNError.Code.configurationReadWriteFailed.rawValue {
            return "iOS refused to save the VPN configuration. You must allow \"Add VPN Configurations\" and the app must be signed with the Network Extension entitlement (paid Apple Developer Program)."
        }
        if ns.domain == "NEConfigurationErrorDomain" {
            return "\(error.localizedDescription) — usually the app or the tunnel extension is not signed with the Network Extension (packet-tunnel-provider) entitlement. See docs/ENTITLEMENTS.md."
        }
        return error.localizedDescription
    }

    private func sendToTunnel(_ command: TunnelCommand) async -> Data? {
        guard let session = manager?.connection as? NETunnelProviderSession,
              session.status == .connected,
              let message = try? JSONEncoder().encode(command) else { return nil }
        return await withCheckedContinuation { continuation in
            do {
                try session.sendProviderMessage(message) { response in
                    continuation.resume(returning: response)
                }
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }

    func removeVPNConfiguration() async {
        await stop()
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            for manager in managers { try await manager.removeFromPreferences() }
            manager = nil
            status = .stopped
        } catch {
            lastError = error.localizedDescription
        }
    }
    #endif

    var isTunnelRunning: Bool {
        #if !ROCKETPROXY_LITE
        return inAppEngine == nil && status == .running
        #else
        return false
        #endif
    }

    var isInAppRunning: Bool { inAppEngine != nil }

    // MARK: - Statistics

    private func startStatsTimer() {
        guard statsTimer == nil else { return }
        statsTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refreshStatistics() }
        }
        Task { await refreshStatistics() }
    }

    private func stopStatsTimer() {
        statsTimer?.invalidate()
        statsTimer = nil
    }

    func refreshStatistics() async {
        autoBypassedHosts = autoBypassStore.load().sorted()
        if let engine = inAppEngine {
            statistics = engine.statistics
            return
        }
        #if !ROCKETPROXY_LITE
        if let data = await sendToTunnel(.statistics),
           let stats = try? JSONDecoder().decode(ProxyStatistics.self, from: data) {
            statistics = stats
        }
        #endif
    }

    // MARK: - Traffic

    func clearTraffic() async {
        if let recorder = inAppRecorder, inAppEngine != nil {
            recorder.clear()
            return
        }
        #if !ROCKETPROXY_LITE
        if isTunnelRunning, await sendToTunnel(.clearTraffic) != nil {
            return
        }
        #endif
        try? SharedEnvironment.trafficLayout.clear()
        DarwinNotification.post(DarwinNotification.trafficUpdated)
    }

    // MARK: - Profiles

    func save(_ configuration: ProxyConfiguration) async {
        configurationSet.upsert(configuration)
        await persist()
    }

    func select(_ id: UUID) async {
        configurationSet.activeID = id
        await persist()
    }

    func delete(_ id: UUID) async {
        configurationSet.remove(id: id)
        await persist()
    }

    func duplicate(_ configuration: ProxyConfiguration) async {
        var copy = configuration
        copy.id = UUID()
        copy.name = configuration.name + " copy"
        configurationSet.upsert(copy)
        await persist()
    }

    var needsRestartForPort: Bool {
        guard let runningPort else { return false }
        return isInAppRunning && runningPort != activeConfiguration.port
    }

    private func persist() async {
        do {
            try store.save(configurationSet)
        } catch {
            lastError = "Could not save profiles: \(error.localizedDescription)"
        }
        await applyLiveConfiguration()
    }

    private func applyLiveConfiguration() async {
        if let engine = inAppEngine {
            engine.updateConfiguration(activeConfiguration)
        }
        #if !ROCKETPROXY_LITE
        if isTunnelRunning {
            _ = await sendToTunnel(.reloadConfiguration)
        }
        #endif
    }

    func clearAutoBypass() async {
        autoBypassStore.save([])
        autoBypassedHosts = []
        await applyLiveConfiguration()
    }

    func removeAutoBypass(_ host: String) async {
        var hosts = autoBypassStore.load()
        hosts.remove(host)
        autoBypassStore.save(hosts)
        autoBypassedHosts = hosts.sorted()
        await applyLiveConfiguration()
    }

    /// Tells the running proxy that the CA changed (generated, regenerated or deleted).
    func certificateAuthorityChanged() async {
        certificateAuthority.invalidateCache()
        await applyLiveConfiguration()
    }

    // MARK: - Certificate install

    var certificateDownloadURL: URL? {
        guard status == .running else { return nil }
        return URL(string: "http://127.0.0.1:\(runningPort ?? activeConfiguration.port)/ca.cer")
    }
}
