import Foundation

/// Locations shared by the app and the packet tunnel extension.
///
/// With the App Group entitlement (full build), everything lives in the group container so the
/// extension can write traffic that the app reads. Without it (RocketProxyLite, free signing),
/// `containerURL` returns nil and the app's own Application Support directory is used.
enum SharedEnvironment {
    static let appGroupInfoKey = "RPAppGroupIdentifier"

    /// App Group names to try, in order. Re-signing tools often replace bundle IDs and App Groups,
    /// so besides the build-time value (Info.plist) we also try `group.<app bundle ID>`.
    /// The extension's bundle ID is the app's plus ".tunnel".
    static var appGroupCandidates: [String] {
        var candidates: [String] = []
        if let value = Bundle.main.object(forInfoDictionaryKey: appGroupInfoKey) as? String,
           !value.isEmpty, !value.contains("$(") {
            candidates.append(value)
        }
        if var bundleID = Bundle.main.bundleIdentifier {
            if bundleID.hasSuffix(".tunnel") { bundleID.removeLast(".tunnel".count) }
            let derived = "group." + bundleID
            if !candidates.contains(derived) { candidates.append(derived) }
        }
        return candidates
    }

    /// The first candidate this process is actually entitled to (non-nil container).
    static let resolvedAppGroup: (identifier: String, container: URL)? = {
        for group in appGroupCandidates {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) {
                return (group, url)
            }
        }
        return nil
    }()

    static var appGroupIdentifier: String? { resolvedAppGroup?.identifier }

    static var sharedContainerURL: URL? { resolvedAppGroup?.container }

    static var isUsingAppGroup: Bool { sharedContainerURL != nil }

    static let rootURL: URL = {
        if let shared = sharedContainerURL {
            return shared.appendingPathComponent("RocketProxy", isDirectory: true)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent("RocketProxy", isDirectory: true)
    }()

    static var trafficLayout: TrafficLogLayout {
        TrafficLogLayout(root: rootURL.appendingPathComponent("Traffic", isDirectory: true))
    }

    static var configurationStore: ConfigurationStore {
        ConfigurationStore(fileURL: rootURL.appendingPathComponent("configurations.json"))
    }

    static var autoBypassStore: AutoBypassStore {
        AutoBypassStore(fileURL: rootURL.appendingPathComponent("auto-bypass.json"))
    }

    /// App Group identifiers double as keychain access groups on iOS, which lets the extension
    /// use the CA key the app generated without a separate keychain-access-groups entitlement.
    static var keychainAccessGroup: String? {
        isUsingAppGroup ? appGroupIdentifier : nil
    }

    static var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }
}

/// Darwin notifications cross the app/extension process boundary without payload.
enum DarwinNotification {
    static let trafficUpdated = "com.rocketproxy.notification.traffic-updated"

    static func post(_ name: String) {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name as CFString),
            nil, nil, true
        )
    }

    final class Observer {
        private let handler: () -> Void

        init(name: String, handler: @escaping () -> Void) {
            self.handler = handler
            CFNotificationCenterAddObserver(
                CFNotificationCenterGetDarwinNotifyCenter(),
                Unmanaged.passUnretained(self).toOpaque(),
                { _, observer, _, _, _ in
                    guard let observer else { return }
                    Unmanaged<Observer>.fromOpaque(observer).takeUnretainedValue().handler()
                },
                name as CFString,
                nil,
                .deliverImmediately
            )
        }

        deinit {
            CFNotificationCenterRemoveEveryObserver(
                CFNotificationCenterGetDarwinNotifyCenter(),
                Unmanaged.passUnretained(self).toOpaque()
            )
        }
    }
}

/// Lock-protected value.
final class Locked<Value>: @unchecked Sendable {
    private var value: Value
    private let lock = NSLock()

    init(_ value: Value) {
        self.value = value
    }

    func withLock<R>(_ body: (inout Value) throws -> R) rethrows -> R {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }

    var current: Value {
        withLock { $0 }
    }
}

/// Resolves a continuation exactly once across racing callbacks.
final class OnceFlag: @unchecked Sendable {
    private var claimed = false
    private let lock = NSLock()

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if claimed { return false }
        claimed = true
        return true
    }
}
