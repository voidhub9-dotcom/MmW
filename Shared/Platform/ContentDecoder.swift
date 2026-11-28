import Compression
import Foundation

/// Removes HTTP Content-Encoding (gzip, deflate, br) from a captured body for display and HAR.
/// Partial (truncated) input yields whatever could be decoded.
enum ContentDecoder {
    static func decode(_ bytes: [UInt8], contentEncoding: String, outputLimit: Int) -> [UInt8]? {
        let codings = contentEncoding.lowercased()
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != "identity" }
        guard !codings.isEmpty else { return bytes }
        var current = bytes
        // Codings are listed in the order they were applied; undo them in reverse.
        for coding in codings.reversed() {
            let next: [UInt8]?
            switch coding {
            case "gzip", "x-gzip":
                guard let payload = CompressionFraming.gzipPayload(current) else { return nil }
                next = run(payload, algorithm: COMPRESSION_ZLIB, outputLimit: outputLimit)
            case "deflate":
                next = run(CompressionFraming.zlibPayload(current), algorithm: COMPRESSION_ZLIB, outputLimit: outputLimit)
            case "br":
                next = run(current[...], algorithm: COMPRESSION_BROTLI, outputLimit: outputLimit)
            default:
                return nil
            }
            guard let decoded = next else { return nil }
            current = decoded
        }
        return current
    }

    /// Streams `input` through Apple's decoder. COMPRESSION_ZLIB is raw DEFLATE (RFC 1951).
    private static func run(_ input: ArraySlice<UInt8>, algorithm: compression_algorithm, outputLimit: Int) -> [UInt8]? {
        guard !input.isEmpty else { return [] }
        let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
        defer { stream.deallocate() }
        guard compression_stream_init(stream, COMPRESSION_STREAM_DECODE, algorithm) == COMPRESSION_STATUS_OK else {
            return nil
        }
        defer { compression_stream_destroy(stream) }

        let bufferSize = 64 * 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        var output: [UInt8] = []
        var failed = false
        let contiguous = Array(input)
        contiguous.withUnsafeBufferPointer { source in
            guard let base = source.baseAddress else { return }
            stream.pointee.src_ptr = base
            stream.pointee.src_size = source.count
            while true {
                stream.pointee.dst_ptr = buffer
                stream.pointee.dst_size = bufferSize
                let status = compression_stream_process(stream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                let produced = bufferSize - stream.pointee.dst_size
                if produced > 0 {
                    output.append(contentsOf: UnsafeBufferPointer(start: buffer, count: produced))
                }
                if output.count >= outputLimit {
                    output.removeLast(output.count - outputLimit)
                    return
                }
                switch status {
                case COMPRESSION_STATUS_OK:
                    if produced == 0, stream.pointee.src_size == 0 { return } // truncated input
                case COMPRESSION_STATUS_END:
                    return
                default:
                    failed = true
                    return
                }
            }
        }
        if failed, output.isEmpty { return nil }
        return output
    }
}
