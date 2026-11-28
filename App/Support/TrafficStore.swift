import Foundation
import SwiftUI

/// Main-thread view model over the shared traffic log. Tails `exchanges.jsonl` when the tunnel
/// or in-app proxy signals new entries (Darwin notification), with a slow polling fallback.
@MainActor
final class TrafficStore: ObservableObject {
    static let maxInMemory = 5000

    @Published private(set) var exchanges: [CapturedExchange] = [] // newest first
    @Published var filter = TrafficFilter()
    @Published var isPaused = false {
        didSet { if !isPaused { refresh() } }
    }

    private let reader = TrafficLogReader(layout: SharedEnvironment.trafficLayout)
    private var observer: DarwinNotification.Observer?
    private var pollTimer: Timer?
    private var refreshScheduled = false

    func start() {
        guard observer == nil else { return }
        observer = DarwinNotification.Observer(name: DarwinNotification.trafficUpdated) { [weak self] in
            Task { @MainActor in self?.scheduleRefresh() }
        }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        refresh()
    }

    var filtered: [CapturedExchange] { filter.apply(exchanges) }

    var hosts: [String] {
        Array(Set(exchanges.map(\.host))).sorted()
    }

    var counts: (total: Int, decrypted: Int, tunnels: Int, errors: Int) {
        var decrypted = 0, tunnels = 0, errors = 0
        for e in exchanges {
            switch e.kind {
            case .https: decrypted += 1
            case .tunnel: tunnels += 1
            case .http: break
            }
            if e.error != nil || (e.statusCode ?? 0) >= 500 { errors += 1 }
        }
        return (exchanges.count, decrypted, tunnels, errors)
    }

    func exchange(id: UUID) -> CapturedExchange? {
        exchanges.first { $0.id == id }
    }

    private func scheduleRefresh() {
        guard !refreshScheduled else { return }
        refreshScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            Task { @MainActor in
                self?.refreshScheduled = false
                self?.refresh()
            }
        }
    }

    func refresh() {
        guard !isPaused else { return }
        let (new, reset) = reader.readNew()
        if reset { exchanges.removeAll() }
        guard !new.isEmpty else { return }
        var merged = Array(new.reversed()) + exchanges
        if merged.count > Self.maxInMemory { merged.removeLast(merged.count - Self.maxInMemory) }
        exchanges = merged
    }

    /// Clears the on-screen list; the caller clears the on-disk log through ProxyController.
    func resetAfterClear() {
        reader.reset()
        exchanges.removeAll()
    }

    func body(_ file: String?) -> [UInt8]? {
        guard let file else { return nil }
        return reader.loadBody(file)
    }

    /// Writes a HAR file to a temporary location for sharing.
    func exportHAR(_ entries: [CapturedExchange]) throws -> URL {
        let data = try HARExporter.export(entries, creatorVersion: SharedEnvironment.appVersion) { [reader] name in
            reader.loadBody(name)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("HAR", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("RocketProxy-\(formatter.string(from: Date())).har")
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
