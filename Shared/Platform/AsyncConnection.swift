import Foundation
import Network

enum ProxyNetworkError: LocalizedError {
    case timeout
    case cancelled
    case unexpectedEOF
    case upstreamClosed
    case invalidPort

    var errorDescription: String? {
        switch self {
        case .timeout: return "Connection timed out"
        case .cancelled: return "Connection cancelled"
        case .unexpectedEOF: return "Connection closed in the middle of a message"
        case .upstreamClosed: return "Server closed the connection without a response"
        case .invalidPort: return "Invalid port"
        }
    }
}

/// async/await wrapper around NWConnection.
final class AsyncConnection: @unchecked Sendable {
    let connection: NWConnection
    let queue: DispatchQueue
    private let eof = Locked(false)

    init(_ connection: NWConnection, queue: DispatchQueue) {
        self.connection = connection
        self.queue = queue
    }

    var remoteDescription: String {
        switch connection.endpoint {
        case .hostPort(let host, let port): return "\(host):\(port)"
        default: return "\(connection.endpoint)"
        }
    }

    /// Starts the connection and waits until it is ready (for TLS: handshake complete).
    func start(timeout: TimeInterval = 20) async throws {
        let once = OnceFlag()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    if once.claim() { continuation.resume() }
                case .failed(let error):
                    if once.claim() { continuation.resume(throwing: error) }
                case .waiting(let error):
                    // Outbound connection cannot proceed right now (DNS failure, no route, refused).
                    if once.claim() {
                        continuation.resume(throwing: error)
                        self?.connection.cancel()
                    }
                case .cancelled:
                    if once.claim() { continuation.resume(throwing: ProxyNetworkError.cancelled) }
                default:
                    break
                }
            }
            connection.start(queue: queue)
            queue.asyncAfter(deadline: .now() + timeout) { [weak self] in
                if once.claim() {
                    continuation.resume(throwing: ProxyNetworkError.timeout)
                    self?.connection.cancel()
                }
            }
        }
    }

    /// Next chunk of bytes, or nil at end of stream.
    func receive(maximum: Int = 64 * 1024) async throws -> Data? {
        if eof.current { return nil }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data?, Error>) in
            connection.receive(minimumIncompleteLength: 1, maximumLength: max(1, maximum)) { [weak self] data, _, isComplete, error in
                if isComplete { self?.eof.withLock { $0 = true } }
                if let data, !data.isEmpty {
                    continuation.resume(returning: data)
                } else if let error {
                    continuation.resume(throwing: error)
                } else {
                    // Empty read without error: the peer finished sending.
                    self?.eof.withLock { $0 = true }
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    func send(_ data: Data) async throws {
        guard !data.isEmpty else { return }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            })
        }
    }

    func send<C: Collection>(_ bytes: C) async throws where C.Element == UInt8 {
        try await send(Data(bytes))
    }

    /// Half-close: tells the peer we are done sending (TCP FIN / TLS close_notify).
    func sendEOF() {
        connection.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .idempotent)
    }

    func cancel() {
        connection.cancel()
    }
}

/// Buffered reader over an AsyncConnection for HTTP framing.
final class StreamReader: @unchecked Sendable {
    let connection: AsyncConnection
    private var buffer: [UInt8] = []

    init(_ connection: AsyncConnection) {
        self.connection = connection
    }

    var bufferedCount: Int { buffer.count }

    /// Reads one HTTP head (start line + headers + blank line).
    /// Returns nil on a clean EOF before any byte of a new message.
    func readHead(limit: Int = HTTPHeadParser.maxHeadSize) async throws -> [UInt8]? {
        var searchFrom = 0
        while true {
            if let end = HTTPHeadParser.headEnd(in: buffer, from: max(0, searchFrom - 3)) {
                let head = Array(buffer[0..<end])
                buffer.removeFirst(end)
                return head
            }
            searchFrom = buffer.count
            if buffer.count > limit { throw HTTPParseError.headTooLarge }
            guard let chunk = try await connection.receive() else {
                if buffer.allSatisfy({ $0 == 0x0D || $0 == 0x0A }) { return nil }
                throw ProxyNetworkError.unexpectedEOF
            }
            buffer.append(contentsOf: chunk)
        }
    }

    /// Up to `count` bytes (buffered first), or nil at EOF.
    func read(upTo count: Int) async throws -> [UInt8]? {
        if buffer.isEmpty {
            guard let chunk = try await connection.receive(maximum: max(1, count)) else { return nil }
            buffer.append(contentsOf: chunk)
        }
        let take = min(count, buffer.count)
        let out = Array(buffer[0..<take])
        buffer.removeFirst(take)
        return out
    }

    /// Ensures at least one byte is buffered and returns it without consuming it.
    func peekByte() async throws -> UInt8? {
        if buffer.isEmpty {
            guard let chunk = try await connection.receive() else { return nil }
            buffer.append(contentsOf: chunk)
        }
        return buffer.first
    }

    func unread<C: Collection>(_ bytes: C) where C.Element == UInt8 {
        buffer.insert(contentsOf: bytes, at: 0)
    }

    func drain() -> [UInt8] {
        defer { buffer.removeAll() }
        return buffer
    }
}

enum Relay {
    /// Copies bytes in both directions until both sides finish, then cancels both connections.
    /// - Returns: bytes copied a→b and b→a (including the initial bytes).
    static func pipe(_ a: AsyncConnection, initialToB: [UInt8], _ b: AsyncConnection, initialToA: [UInt8]) async -> (aToB: Int64, bToA: Int64) {
        async let up = pump(from: a, to: b, initial: initialToB)
        async let down = pump(from: b, to: a, initial: initialToA)
        let result = await (up, down)
        a.cancel()
        b.cancel()
        return (result.0, result.1)
    }

    private static func pump(from source: AsyncConnection, to destination: AsyncConnection, initial: [UInt8]) async -> Int64 {
        var total: Int64 = 0
        do {
            if !initial.isEmpty {
                try await destination.send(initial)
                total += Int64(initial.count)
            }
            while let data = try await source.receive() {
                try await destination.send(data)
                total += Int64(data.count)
            }
            destination.sendEOF()
        } catch {
            // Either side failed: tear both down so the opposite pump also finishes.
            source.cancel()
            destination.cancel()
        }
        return total
    }

    /// Forwards one message body according to its framing, unchanged, while capturing a bounded
    /// de-chunked copy.
    static func body(_ framing: BodyFraming, from reader: StreamReader, to destination: AsyncConnection, capture: BodyCapture) async throws {
        switch framing {
        case .none:
            return
        case .contentLength(let length):
            var remaining = length
            while remaining > 0 {
                guard let chunk = try await reader.read(upTo: Int(min(remaining, 64 * 1024))) else {
                    throw ProxyNetworkError.unexpectedEOF
                }
                try await destination.send(chunk)
                capture.append(chunk)
                remaining -= Int64(chunk.count)
            }
        case .chunked:
            var decoder = ChunkedDecoder()
            while !decoder.isComplete {
                guard let chunk = try await reader.read(upTo: 64 * 1024) else { throw ProxyNetworkError.unexpectedEOF }
                let (consumed, payload) = try decoder.feed(chunk)
                try await destination.send(chunk[0..<consumed])
                capture.append(payload)
                if consumed < chunk.count { reader.unread(chunk[consumed...]) }
            }
        case .untilClose:
            while let chunk = try await reader.read(upTo: 64 * 1024) {
                try await destination.send(chunk)
                capture.append(chunk)
            }
        }
    }
}
