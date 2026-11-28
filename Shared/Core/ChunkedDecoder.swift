import Foundation

/// Incremental decoder for `Transfer-Encoding: chunked`.
/// `feed` reports how many input bytes belong to the chunked body so the caller can forward
/// exactly those bytes unchanged and keep any remainder for the next message on the connection.
public struct ChunkedDecoder: Sendable {
    private enum State: Sendable {
        case sizeLine
        case data(remaining: UInt64)
        case dataTerminator
        case trailer
        case done
    }

    public static let maxLineLength = 8 * 1024

    private var state: State = .sizeLine
    private var line: [UInt8] = []

    public init() {}

    public var isComplete: Bool {
        if case .done = state { return true }
        return false
    }

    public mutating func feed(_ input: [UInt8]) throws -> (consumed: Int, payload: [UInt8]) {
        var payload: [UInt8] = []
        var i = 0
        let n = input.count
        while i < n {
            switch state {
            case .done:
                return (i, payload)
            case .data(let remaining):
                let take = Int(min(UInt64(n - i), remaining))
                payload.append(contentsOf: input[i..<(i + take)])
                i += take
                let left = remaining - UInt64(take)
                state = left == 0 ? .dataTerminator : .data(remaining: left)
            case .sizeLine, .dataTerminator, .trailer:
                let byte = input[i]
                i += 1
                if byte != 0x0A {
                    line.append(byte)
                    if line.count > Self.maxLineLength { throw HTTPParseError.lineTooLong }
                    continue
                }
                if line.last == 0x0D { line.removeLast() }
                let current = line
                line.removeAll(keepingCapacity: true)
                try finishLine(current)
            }
        }
        return (i, payload)
    }

    private mutating func finishLine(_ current: [UInt8]) throws {
        switch state {
        case .sizeLine:
            let sizePart = current.prefix { $0 != 0x3B } // ';' starts chunk extensions
            let text = String(decoding: sizePart, as: UTF8.self).trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty, text.count <= 15, let size = UInt64(text, radix: 16) else {
                throw HTTPParseError.invalidChunk
            }
            state = size == 0 ? .trailer : .data(remaining: size)
        case .dataTerminator:
            guard current.isEmpty else { throw HTTPParseError.invalidChunk }
            state = .sizeLine
        case .trailer:
            if current.isEmpty { state = .done }
        case .data, .done:
            break
        }
    }
}

/// Bounded copy of a body as it streams past. Keeps the first `limit` bytes and counts the rest.
public final class BodyCapture: @unchecked Sendable {
    public let limit: Int
    public private(set) var bytes: [UInt8] = []
    public private(set) var totalSize: Int64 = 0
    public private(set) var truncated = false

    private let lock = NSLock()

    public init(limit: Int) {
        self.limit = max(0, limit)
    }

    public func append<C: Collection>(_ chunk: C) where C.Element == UInt8 {
        lock.lock()
        defer { lock.unlock() }
        totalSize += Int64(chunk.count)
        let room = limit - bytes.count
        if room <= 0 {
            if !chunk.isEmpty { truncated = true }
            return
        }
        if chunk.count <= room {
            bytes.append(contentsOf: chunk)
        } else {
            bytes.append(contentsOf: chunk.prefix(room))
            truncated = true
        }
    }

    public func snapshot() -> (bytes: [UInt8], total: Int64, truncated: Bool) {
        lock.lock()
        defer { lock.unlock() }
        return (bytes, totalSize, truncated)
    }
}
