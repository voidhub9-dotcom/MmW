import Foundation

/// Ordered, case-insensitive HTTP header list. Order and original casing are preserved
/// because the captured copy is shown to the user exactly as it travelled.
public struct HTTPHeaders: Equatable, Hashable, Codable, Sendable, Sequence {
    public struct Field: Equatable, Hashable, Codable, Sendable {
        public var name: String
        public var value: String

        public init(name: String, value: String) {
            self.name = name
            self.value = value
        }
    }

    public private(set) var fields: [Field]

    public init(_ fields: [Field] = []) {
        self.fields = fields
    }

    public init(_ pairs: [(String, String)]) {
        self.fields = pairs.map { Field(name: $0.0, value: $0.1) }
    }

    public var count: Int { fields.count }
    public var isEmpty: Bool { fields.isEmpty }

    public func makeIterator() -> IndexingIterator<[Field]> {
        fields.makeIterator()
    }

    public subscript(name: String) -> String? {
        let key = name.lowercased()
        return fields.first { $0.name.lowercased() == key }?.value
    }

    public func values(for name: String) -> [String] {
        let key = name.lowercased()
        return fields.filter { $0.name.lowercased() == key }.map(\.value)
    }

    public func contains(_ name: String) -> Bool {
        self[name] != nil
    }

    /// Comma-separated list values across all occurrences, lowercased and trimmed.
    public func tokens(for name: String) -> [String] {
        values(for: name)
            .flatMap { $0.split(separator: ",") }
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty }
    }

    public mutating func add(name: String, value: String) {
        fields.append(Field(name: name, value: value))
    }

    public mutating func remove(name: String) {
        let key = name.lowercased()
        fields.removeAll { $0.name.lowercased() == key }
    }

    public mutating func set(name: String, value: String) {
        remove(name: name)
        add(name: name, value: value)
    }

    public mutating func mapValues(_ transform: (Field) -> String) {
        fields = fields.map { Field(name: $0.name, value: transform($0)) }
    }

    /// Wire form, each line terminated by CRLF, without the blank terminating line.
    public var serialized: String {
        fields.map { "\($0.name): \($0.value)\r\n" }.joined()
    }

    /// Approximate size in bytes of the header block on the wire.
    public var wireSize: Int {
        fields.reduce(0) { $0 + $1.name.utf8.count + $1.value.utf8.count + 4 }
    }
}

public struct HTTPRequestHead: Equatable, Sendable {
    public var method: String
    public var target: String
    public var version: String
    public var headers: HTTPHeaders

    public init(method: String, target: String, version: String, headers: HTTPHeaders) {
        self.method = method
        self.target = target
        self.version = version
        self.headers = headers
    }

    public func serialized(target overrideTarget: String? = nil) -> [UInt8] {
        let line = "\(method) \(overrideTarget ?? target) \(version)\r\n"
        return Array((line + headers.serialized + "\r\n").utf8)
    }
}

public struct HTTPResponseHead: Equatable, Sendable {
    public var version: String
    public var status: Int
    public var reason: String
    public var headers: HTTPHeaders

    public init(version: String, status: Int, reason: String, headers: HTTPHeaders) {
        self.version = version
        self.status = status
        self.reason = reason
        self.headers = headers
    }

    public var serialized: [UInt8] {
        Array(("\(version) \(status) \(reason)\r\n" + headers.serialized + "\r\n").utf8)
    }
}

public enum BodyFraming: Equatable, Sendable {
    case none
    case contentLength(Int64)
    case chunked
    case untilClose
}

public enum HTTPParseError: Error, Equatable, CustomStringConvertible {
    case malformedStartLine
    case malformedHeader
    case headTooLarge
    case unsupportedVersion
    case invalidContentLength
    case unsupportedTransferEncoding
    case invalidChunk
    case lineTooLong

    public var description: String {
        switch self {
        case .malformedStartLine: return "Malformed HTTP start line"
        case .malformedHeader: return "Malformed HTTP header"
        case .headTooLarge: return "HTTP head exceeds size limit"
        case .unsupportedVersion: return "Unsupported HTTP version"
        case .invalidContentLength: return "Invalid Content-Length"
        case .unsupportedTransferEncoding: return "Unsupported Transfer-Encoding"
        case .invalidChunk: return "Invalid chunked encoding"
        case .lineTooLong: return "Line exceeds size limit"
        }
    }
}

public enum HTTPHeadParser {
    public static let maxHeadSize = 64 * 1024

    /// Index just past the blank line that terminates an HTTP head, or nil if not yet complete.
    /// Accepts CRLF and bare-LF line endings.
    public static func headEnd(in bytes: [UInt8], from start: Int = 0) -> Int? {
        var i = start
        let n = bytes.count
        while i < n {
            if bytes[i] == 0x0A {
                if i + 1 < n, bytes[i + 1] == 0x0A { return i + 2 }
                if i + 2 < n, bytes[i + 1] == 0x0D, bytes[i + 2] == 0x0A { return i + 3 }
            }
            i += 1
        }
        return nil
    }

    public static func parseRequest(_ head: [UInt8]) throws -> HTTPRequestHead {
        let lines = try splitLines(head)
        guard let first = lines.first else { throw HTTPParseError.malformedStartLine }
        let parts = first.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count == 3 else { throw HTTPParseError.malformedStartLine }
        let method = String(parts[0])
        guard !method.isEmpty, method.allSatisfy({ $0.isLetter || $0 == "-" || $0 == "_" }) else {
            throw HTTPParseError.malformedStartLine
        }
        let version = String(parts[2])
        guard version == "HTTP/1.1" || version == "HTTP/1.0" else { throw HTTPParseError.unsupportedVersion }
        let headers = try parseHeaderLines(lines.dropFirst())
        return HTTPRequestHead(method: method, target: String(parts[1]), version: version, headers: headers)
    }

    public static func parseResponse(_ head: [UInt8]) throws -> HTTPResponseHead {
        let lines = try splitLines(head)
        guard let first = lines.first else { throw HTTPParseError.malformedStartLine }
        let parts = first.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        guard parts.count >= 2 else { throw HTTPParseError.malformedStartLine }
        let version = String(parts[0])
        guard version.hasPrefix("HTTP/1.") else { throw HTTPParseError.unsupportedVersion }
        guard parts[1].count == 3, let status = Int(parts[1]), (100...999).contains(status) else {
            throw HTTPParseError.malformedStartLine
        }
        let reason = parts.count == 3 ? String(parts[2]) : ""
        let headers = try parseHeaderLines(lines.dropFirst())
        return HTTPResponseHead(version: version, status: status, reason: reason, headers: headers)
    }

    private static func splitLines(_ head: [UInt8]) throws -> [String] {
        guard head.count <= maxHeadSize else { throw HTTPParseError.headTooLarge }
        // Split on bytes: in Swift, "\r\n" is a single Character and would not split on "\n".
        // ISO-8859-1 maps every byte, so arbitrary header bytes survive decoding.
        var lines = head.split(separator: 0x0A, omittingEmptySubsequences: false).map { raw -> String in
            let line = raw.last == 0x0D ? raw.dropLast() : raw
            return String(String.UnicodeScalarView(line.map { Unicode.Scalar($0) }))
        }
        while let last = lines.last, last.isEmpty { lines.removeLast() }
        // Tolerate stray empty lines before the start line (RFC 7230 §3.5).
        while let firstLine = lines.first, firstLine.isEmpty { lines.removeFirst() }
        return lines
    }

    private static func parseHeaderLines<S: Sequence>(_ lines: S) throws -> HTTPHeaders where S.Element == String {
        var fields: [HTTPHeaders.Field] = []
        for line in lines {
            if line.isEmpty { break }
            if let c = line.first, c == " " || c == "\t" {
                // obs-fold continuation
                guard !fields.isEmpty else { throw HTTPParseError.malformedHeader }
                fields[fields.count - 1].value += " " + line.trimmingCharacters(in: .whitespaces)
                continue
            }
            guard let colon = line.firstIndex(of: ":") else { throw HTTPParseError.malformedHeader }
            let name = String(line[line.startIndex..<colon])
            guard !name.isEmpty, !name.contains(" "), !name.contains("\t") else { throw HTTPParseError.malformedHeader }
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            fields.append(.init(name: name, value: value))
        }
        return HTTPHeaders(fields)
    }

    public static func requestFraming(_ head: HTTPRequestHead) throws -> BodyFraming {
        let te = head.headers.tokens(for: "Transfer-Encoding")
        if !te.isEmpty {
            guard te.last == "chunked" else { throw HTTPParseError.unsupportedTransferEncoding }
            return .chunked
        }
        if let length = try contentLength(head.headers) {
            return length == 0 ? .none : .contentLength(length)
        }
        return .none
    }

    public static func responseFraming(_ head: HTTPResponseHead, requestMethod: String) throws -> BodyFraming {
        if requestMethod == "HEAD" { return .none }
        if (100..<200).contains(head.status) || head.status == 204 || head.status == 304 { return .none }
        if requestMethod == "CONNECT", (200..<300).contains(head.status) { return .none }
        let te = head.headers.tokens(for: "Transfer-Encoding")
        if !te.isEmpty {
            return te.last == "chunked" ? .chunked : .untilClose
        }
        if let length = try contentLength(head.headers) {
            return length == 0 ? .none : .contentLength(length)
        }
        return .untilClose
    }

    static func contentLength(_ headers: HTTPHeaders) throws -> Int64? {
        let values = headers.values(for: "Content-Length")
            .flatMap { $0.split(separator: ",") }
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let first = values.first else { return nil }
        guard values.allSatisfy({ $0 == first }),
              !first.isEmpty, first.count <= 18, first.allSatisfy({ $0.isASCII && $0.isNumber }),
              let n = Int64(first) else {
            throw HTTPParseError.invalidContentLength
        }
        return n
    }

    public static func isKeepAlive(version: String, headers: HTTPHeaders) -> Bool {
        let connection = headers.tokens(for: "Connection") + headers.tokens(for: "Proxy-Connection")
        if connection.contains("close") { return false }
        if version == "HTTP/1.0" { return connection.contains("keep-alive") }
        return true
    }
}

/// Splits an absolute-form proxy request target (`http://host:port/path?q`) into its parts.
public struct AbsoluteTarget: Equatable, Sendable {
    public var scheme: String
    public var host: String
    public var port: Int
    public var path: String

    public init(scheme: String, host: String, port: Int, path: String) {
        self.scheme = scheme
        self.host = host
        self.port = port
        self.path = path
    }

    public static func parse(_ target: String) -> AbsoluteTarget? {
        guard let schemeEnd = target.range(of: "://") else { return nil }
        let scheme = target[target.startIndex..<schemeEnd.lowerBound].lowercased()
        guard scheme == "http" || scheme == "https" else { return nil }
        let rest = target[schemeEnd.upperBound...]
        let authorityEnd = rest.firstIndex(where: { $0 == "/" || $0 == "?" || $0 == "#" }) ?? rest.endIndex
        var authority = String(rest[rest.startIndex..<authorityEnd])
        if let at = authority.lastIndex(of: "@") { authority = String(authority[authority.index(after: at)...]) }
        var path = String(rest[authorityEnd...])
        if let hash = path.firstIndex(of: "#") { path = String(path[path.startIndex..<hash]) }
        if path.isEmpty { path = "/" } else if path.hasPrefix("?") { path = "/" + path }
        guard let hp = HostPort.parse(authority, defaultPort: scheme == "https" ? 443 : 80) else { return nil }
        return AbsoluteTarget(scheme: scheme, host: hp.host, port: hp.port, path: path)
    }
}

public struct HostPort: Equatable, Sendable {
    public var host: String
    public var port: Int

    public init(host: String, port: Int) {
        self.host = host
        self.port = port
    }

    /// Parses `host`, `host:port`, `[v6]`, `[v6]:port`. Host is returned lowercased without brackets.
    public static func parse(_ authority: String, defaultPort: Int) -> HostPort? {
        var host: Substring
        var portPart: Substring?
        if authority.hasPrefix("[") {
            guard let close = authority.firstIndex(of: "]") else { return nil }
            host = authority[authority.index(after: authority.startIndex)..<close]
            let after = authority[authority.index(after: close)...]
            if after.hasPrefix(":") { portPart = after.dropFirst() } else if !after.isEmpty { return nil }
        } else if let colon = authority.lastIndex(of: ":"), authority.firstIndex(of: ":") == colon {
            host = authority[authority.startIndex..<colon]
            portPart = authority[authority.index(after: colon)...]
        } else {
            host = Substring(authority)
        }
        guard !host.isEmpty, host.count <= 253 else { return nil }
        guard host.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "-._:%".contains($0)) }) else { return nil }
        var port = defaultPort
        if let p = portPart {
            guard let value = Int(p), (1...65535).contains(value) else { return nil }
            port = value
        }
        return HostPort(host: host.lowercased(), port: port)
    }
}
