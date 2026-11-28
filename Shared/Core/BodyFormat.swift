import Foundation

public enum BodyKind: String, Sendable {
    case json, text, image, binary, empty
}

public enum BodyFormat {
    public static func kind(of bytes: [UInt8], contentType: String?) -> BodyKind {
        if bytes.isEmpty { return .empty }
        let type = contentType?.lowercased() ?? ""
        if type.contains("json") { return isValidJSON(bytes) ? .json : .text }
        if type.hasPrefix("image/") { return .image }
        if type.hasPrefix("text/") || type.contains("xml") || type.contains("javascript")
            || type.contains("x-www-form-urlencoded") || type.contains("graphql") || type.contains("html") {
            return .text
        }
        if looksLikeText(bytes) { return isValidJSON(bytes) ? .json : .text }
        return .binary
    }

    public static func isValidJSON(_ bytes: [UInt8]) -> Bool {
        (try? JSONSerialization.jsonObject(with: Data(bytes), options: [.fragmentsAllowed])) != nil
    }

    public static func looksLikeText(_ bytes: [UInt8]) -> Bool {
        let sample = Array(bytes.prefix(4096))
        guard !sample.isEmpty else { return false }
        for b in sample where b < 0x20 && b != 0x09 && b != 0x0A && b != 0x0D { return false }
        // A truncated sample may split one multi-byte character at the end.
        let replacements = String(decoding: sample, as: UTF8.self).unicodeScalars.filter { $0 == "\u{FFFD}" }.count
        return replacements <= 1
    }

    /// Re-indents JSON text without reordering keys or touching string contents.
    /// Returns nil if the input is not valid JSON.
    public static func prettyJSON(_ bytes: [UInt8], indent: String = "  ") -> String? {
        guard isValidJSON(bytes), let text = String(bytes: bytes, encoding: .utf8) else { return nil }
        var out = ""
        out.reserveCapacity(text.utf8.count + text.utf8.count / 4)
        var level = 0
        var inString = false
        var escaped = false
        let chars = Array(text)
        var i = 0
        func newline() {
            out.append("\n")
            out.append(String(repeating: indent, count: level))
        }
        while i < chars.count {
            let c = chars[i]
            if inString {
                out.append(c)
                if escaped { escaped = false } else if c == "\\" { escaped = true } else if c == "\"" { inString = false }
                i += 1
                continue
            }
            switch c {
            case "\"":
                inString = true
                out.append(c)
            case "{", "[":
                // Keep empty containers compact.
                var j = i + 1
                while j < chars.count, chars[j].isWhitespace { j += 1 }
                if j < chars.count, (c == "{" && chars[j] == "}") || (c == "[" && chars[j] == "]") {
                    out.append(c)
                    out.append(chars[j])
                    i = j
                } else {
                    out.append(c)
                    level += 1
                    newline()
                }
            case "}", "]":
                level = max(0, level - 1)
                newline()
                out.append(c)
            case ",":
                out.append(c)
                newline()
            case ":":
                out.append(": ")
            case " ", "\t", "\n", "\r":
                break
            default:
                out.append(c)
            }
            i += 1
        }
        return out
    }

    public static func hexDump(_ bytes: [UInt8], limit: Int = 64 * 1024) -> String {
        var lines: [String] = []
        let slice = bytes.prefix(limit)
        var offset = 0
        while offset < slice.count {
            let row = slice[offset..<min(offset + 16, slice.count)]
            let hex = row.map { String(format: "%02x", $0) }
            let padded = (hex + Array(repeating: "  ", count: 16 - hex.count))
            let left = padded[0..<8].joined(separator: " ")
            let right = padded[8..<16].joined(separator: " ")
            let ascii = String(row.map { (0x20...0x7E).contains($0) ? Character(UnicodeScalar($0)) : "." })
            lines.append(String(format: "%08x  ", offset) + left + "  " + right + "  |" + ascii + "|")
            offset += 16
        }
        if bytes.count > limit { lines.append("… \(bytes.count - limit) more bytes") }
        return lines.joined(separator: "\n")
    }

    public static func byteCount(_ n: Int64) -> String {
        if n < 1024 { return "\(n) B" }
        let units = ["KB", "MB", "GB"]
        var value = Double(n) / 1024
        var unit = 0
        while value >= 1024, unit < units.count - 1 {
            value /= 1024
            unit += 1
        }
        return String(format: value < 10 ? "%.1f %@" : "%.0f %@", value, units[unit])
    }
}

/// Framing helpers for compressed bodies. The DEFLATE decoding itself is platform code
/// (Apple's Compression framework); these strip gzip/zlib wrappers to get a raw DEFLATE stream.
public enum CompressionFraming {
    /// Raw DEFLATE payload of a gzip member (RFC 1952), or nil if the header is invalid.
    /// Truncated input is allowed: the payload is whatever follows the header.
    public static func gzipPayload(_ b: [UInt8]) -> ArraySlice<UInt8>? {
        guard b.count >= 10, b[0] == 0x1F, b[1] == 0x8B, b[2] == 8 else { return nil }
        let flags = b[3]
        var i = 10
        if flags & 0x04 != 0 { // FEXTRA
            guard i + 2 <= b.count else { return nil }
            let xlen = Int(b[i]) | (Int(b[i + 1]) << 8)
            i += 2 + xlen
        }
        if flags & 0x08 != 0 { // FNAME
            while i < b.count, b[i] != 0 { i += 1 }
            i += 1
        }
        if flags & 0x10 != 0 { // FCOMMENT
            while i < b.count, b[i] != 0 { i += 1 }
            i += 1
        }
        if flags & 0x02 != 0 { i += 2 } // FHCRC
        guard i <= b.count else { return nil }
        return b[i...]
    }

    /// Raw DEFLATE payload of a zlib stream (RFC 1950). Content-Encoding "deflate" is meant to be
    /// zlib-wrapped, but some servers send raw DEFLATE; in that case the input is returned as-is.
    public static func zlibPayload(_ b: [UInt8]) -> ArraySlice<UInt8> {
        guard b.count >= 2 else { return b[...] }
        let cmf = UInt16(b[0]), flg = UInt16(b[1])
        let validHeader = (cmf & 0x0F) == 8 && (cmf >> 4) <= 7 && ((cmf << 8) | flg) % 31 == 0 && (flg & 0x20) == 0
        return validHeader ? b[2...] : b[...]
    }
}
