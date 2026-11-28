import Foundation

/// A named proxy profile. Persisted as JSON in the shared container and read by both the app
/// and the packet tunnel extension.
public struct ProxyConfiguration: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var port: UInt16
    /// In-app mode only: accept connections from other devices on the LAN.
    public var listenOnAllInterfaces: Bool
    /// Master switch for TLS interception. Off means every CONNECT is an opaque tunnel.
    public var decryptHTTPS: Bool
    /// Hosts allowed to be decrypted (patterns). Nothing is decrypted unless listed here.
    public var decryptHosts: [String]
    /// Hosts the system sends directly, bypassing the proxy (NEProxySettings.exceptionList).
    public var bypassHosts: [String]
    public var captureBodies: Bool
    public var maxCapturedBodyBytes: Int
    /// Mask credentials, cookies and token-like fields before anything is written to disk.
    public var redactSensitiveData: Bool
    /// Record opaque CONNECT tunnels (host, port, byte counts).
    public var recordTunnels: Bool

    public init(
        id: UUID = UUID(),
        name: String = "Default",
        port: UInt16 = 9090,
        listenOnAllInterfaces: Bool = false,
        decryptHTTPS: Bool = false,
        decryptHosts: [String] = [],
        bypassHosts: [String] = ProxyConfiguration.defaultBypassHosts,
        captureBodies: Bool = true,
        maxCapturedBodyBytes: Int = 1_048_576,
        redactSensitiveData: Bool = true,
        recordTunnels: Bool = true
    ) {
        self.id = id
        self.name = name
        self.port = port
        self.listenOnAllInterfaces = listenOnAllInterfaces
        self.decryptHTTPS = decryptHTTPS
        self.decryptHosts = decryptHosts
        self.bypassHosts = bypassHosts
        self.captureBodies = captureBodies
        self.maxCapturedBodyBytes = maxCapturedBodyBytes
        self.redactSensitiveData = redactSensitiveData
        self.recordTunnels = recordTunnels
    }

    public static let defaultBypassHosts = ["localhost", "127.0.0.1", "*.local"]
    public static let bodyLimitRange = 16 * 1024 ... 16 * 1024 * 1024
    public static let portRange: ClosedRange<UInt16> = 1024...65535

    /// Effective capture limit (0 when body capture is off).
    public var effectiveBodyLimit: Int {
        guard captureBodies else { return 0 }
        return min(max(maxCapturedBodyBytes, Self.bodyLimitRange.lowerBound), Self.bodyLimitRange.upperBound)
    }

    public var validationErrors: [String] {
        var errors: [String] = []
        if name.trimmingCharacters(in: .whitespaces).isEmpty { errors.append("Name must not be empty.") }
        if !Self.portRange.contains(port) { errors.append("Port must be between 1024 and 65535.") }
        for host in decryptHosts where !HostPattern(host).isValid {
            errors.append("Invalid decryption host pattern: \(host)")
        }
        return errors
    }
}

public struct ConfigurationSet: Codable, Equatable, Sendable {
    public var configurations: [ProxyConfiguration]
    public var activeID: UUID

    public init(configurations: [ProxyConfiguration], activeID: UUID) {
        self.configurations = configurations
        self.activeID = activeID
    }

    public static func makeDefault() -> ConfigurationSet {
        let config = ProxyConfiguration()
        return ConfigurationSet(configurations: [config], activeID: config.id)
    }

    public var active: ProxyConfiguration {
        configurations.first { $0.id == activeID } ?? configurations.first ?? ProxyConfiguration()
    }

    public mutating func upsert(_ config: ProxyConfiguration) {
        if let index = configurations.firstIndex(where: { $0.id == config.id }) {
            configurations[index] = config
        } else {
            configurations.append(config)
        }
    }

    public mutating func remove(id: UUID) {
        guard configurations.count > 1 else { return }
        configurations.removeAll { $0.id == id }
        if activeID == id, let first = configurations.first { activeID = first.id }
    }
}

public enum StatusClass: String, Codable, CaseIterable, Sendable, Identifiable {
    case informational = "1xx"
    case success = "2xx"
    case redirect = "3xx"
    case clientError = "4xx"
    case serverError = "5xx"
    case failed = "Failed"

    public var id: String { rawValue }
}

/// One captured exchange. For `.tunnel`, only connection metadata is known.
public struct CapturedExchange: Codable, Equatable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable, Identifiable {
        case http
        case https
        case tunnel

        public var id: String { rawValue }

        public var label: String {
            switch self {
            case .http: return "HTTP"
            case .https: return "HTTPS (decrypted)"
            case .tunnel: return "Tunnel (encrypted)"
            }
        }
    }

    public var id: UUID
    public var kind: Kind
    public var startedAt: Date
    public var requestSentAt: Date?
    public var responseStartedAt: Date?
    public var completedAt: Date?

    public var method: String
    public var scheme: String
    public var host: String
    public var port: Int
    public var path: String
    public var httpVersion: String

    public var requestHeaders: HTTPHeaders
    public var requestBodySize: Int64
    public var requestBodyFile: String?
    public var requestBodyTruncated: Bool

    public var statusCode: Int?
    public var statusText: String?
    public var responseHTTPVersion: String?
    public var responseHeaders: HTTPHeaders?
    public var responseBodySize: Int64
    public var responseBodyFile: String?
    public var responseBodyTruncated: Bool
    /// True when the stored response body has had its Content-Encoding (gzip/deflate/br) removed.
    public var responseBodyDecoded: Bool

    public var bytesUp: Int64
    public var bytesDown: Int64

    public var error: String?
    public var note: String?
    public var redacted: Bool

    public init(
        id: UUID = UUID(),
        kind: Kind,
        startedAt: Date = Date(),
        method: String,
        scheme: String,
        host: String,
        port: Int,
        path: String,
        httpVersion: String = "HTTP/1.1",
        requestHeaders: HTTPHeaders = HTTPHeaders()
    ) {
        self.id = id
        self.kind = kind
        self.startedAt = startedAt
        self.method = method
        self.scheme = scheme
        self.host = host
        self.port = port
        self.path = path
        self.httpVersion = httpVersion
        self.requestHeaders = requestHeaders
        self.requestBodySize = 0
        self.requestBodyTruncated = false
        self.responseBodySize = 0
        self.responseBodyTruncated = false
        self.responseBodyDecoded = false
        self.bytesUp = 0
        self.bytesDown = 0
        self.redacted = false
    }

    public var url: String {
        if kind == .tunnel { return "\(host):\(port)" }
        let defaultPort = scheme == "https" ? 443 : 80
        let hostPart = host.contains(":") ? "[\(host)]" : host
        let portPart = port == defaultPort ? "" : ":\(port)"
        return "\(scheme)://\(hostPart)\(portPart)\(path)"
    }

    public var durationMilliseconds: Double? {
        guard let end = completedAt else { return nil }
        return max(0, end.timeIntervalSince(startedAt) * 1000)
    }

    public var mimeType: String? {
        guard let value = responseHeaders?["Content-Type"] else { return nil }
        return value.split(separator: ";").first.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
    }

    public var requestMimeType: String? {
        requestHeaders["Content-Type"]?.split(separator: ";").first.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
    }

    public var statusClass: StatusClass? {
        if error != nil, statusCode == nil { return .failed }
        guard let code = statusCode else { return nil }
        switch code {
        case 100..<200: return .informational
        case 200..<300: return .success
        case 300..<400: return .redirect
        case 400..<500: return .clientError
        default: return .serverError
        }
    }

    public var queryItems: [(name: String, value: String)] {
        guard let q = path.firstIndex(of: "?") else { return [] }
        return path[path.index(after: q)...]
            .split(separator: "&", omittingEmptySubsequences: true)
            .map { pair in
                let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                let name = String(parts[0]).removingPercentEncoding ?? String(parts[0])
                let raw = parts.count > 1 ? String(parts[1]) : ""
                return (name, raw.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? raw)
            }
    }
}

public struct ProxyStatistics: Codable, Equatable, Sendable {
    public var activeConnections: Int
    public var totalConnections: Int
    public var recordedExchanges: Int
    public var bytesIn: Int64
    public var bytesOut: Int64
    public var startedAt: Date?
    public var listeningPort: UInt16?
    public var lastError: String?

    public init(activeConnections: Int = 0, totalConnections: Int = 0, recordedExchanges: Int = 0,
                bytesIn: Int64 = 0, bytesOut: Int64 = 0, startedAt: Date? = nil,
                listeningPort: UInt16? = nil, lastError: String? = nil) {
        self.activeConnections = activeConnections
        self.totalConnections = totalConnections
        self.recordedExchanges = recordedExchanges
        self.bytesIn = bytesIn
        self.bytesOut = bytesOut
        self.startedAt = startedAt
        self.listeningPort = listeningPort
        self.lastError = lastError
    }
}

/// Messages from the app to the running tunnel extension (NETunnelProviderSession.sendProviderMessage).
public enum TunnelCommand: String, Codable, Sendable {
    case reloadConfiguration
    case statistics
    case clearTraffic
}
