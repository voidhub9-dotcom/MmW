import Foundation

/// HAR 1.2 (http://www.softwareishard.com/blog/har-12-spec/) export of captured exchanges.
public enum HARExporter {
    public struct Log: Codable { public var log: Body }

    public struct Body: Codable {
        public var version = "1.2"
        public var creator: Creator
        public var entries: [Entry]
        public var comment: String?
    }

    public struct Creator: Codable {
        public var name: String
        public var version: String
    }

    public struct NameValue: Codable, Equatable {
        public var name: String
        public var value: String
    }

    public struct PostData: Codable {
        public var mimeType: String
        public var text: String
        public var comment: String?
    }

    public struct Request: Codable {
        public var method: String
        public var url: String
        public var httpVersion: String
        public var cookies: [NameValue]
        public var headers: [NameValue]
        public var queryString: [NameValue]
        public var postData: PostData?
        public var headersSize: Int
        public var bodySize: Int64
    }

    public struct Content: Codable {
        public var size: Int64
        public var mimeType: String
        public var text: String?
        public var encoding: String?
        public var comment: String?
    }

    public struct Response: Codable {
        public var status: Int
        public var statusText: String
        public var httpVersion: String
        public var cookies: [NameValue]
        public var headers: [NameValue]
        public var content: Content
        public var redirectURL: String
        public var headersSize: Int
        public var bodySize: Int64
    }

    public struct Timings: Codable {
        public var blocked: Double = -1
        public var dns: Double = -1
        public var connect: Double = -1
        public var ssl: Double = -1
        public var send: Double
        public var wait: Double
        public var receive: Double
    }

    public struct Entry: Codable {
        public var startedDateTime: String
        public var time: Double
        public var request: Request
        public var response: Response
        public var cache: [String: String] = [:]
        public var timings: Timings
        public var serverIPAddress: String?
        public var comment: String?
    }

    /// - Parameter bodyLoader: returns the stored body bytes for a body file name.
    public static func export(
        _ exchanges: [CapturedExchange],
        creatorVersion: String,
        bodyLoader: (String) -> [UInt8]?
    ) throws -> Data {
        let entries = exchanges.sorted { $0.startedAt < $1.startedAt }.map { entry(for: $0, bodyLoader: bodyLoader) }
        let log = Log(log: Body(
            creator: Creator(name: "RocketProxy", version: creatorVersion),
            entries: entries,
            comment: "Exported locally by RocketProxy. Sensitive values may be redacted."
        ))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        return try encoder.encode(log)
    }

    static let dateFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static func entry(for e: CapturedExchange, bodyLoader: (String) -> [UInt8]?) -> Entry {
        let started = e.startedAt
        let sent = e.requestSentAt ?? started
        let firstByte = e.responseStartedAt ?? sent
        let end = e.completedAt ?? firstByte
        let send = max(0, sent.timeIntervalSince(started) * 1000)
        let wait = max(0, firstByte.timeIntervalSince(sent) * 1000)
        let receive = max(0, end.timeIntervalSince(firstByte) * 1000)

        let url = e.kind == .tunnel ? "https://\(e.host):\(e.port)/" : e.url
        var requestBody: PostData?
        if let file = e.requestBodyFile, let bytes = bodyLoader(file), !bytes.isEmpty {
            let (text, isBase64) = textOrBase64(bytes)
            requestBody = PostData(
                mimeType: e.requestHeaders["Content-Type"] ?? "application/octet-stream",
                text: text,
                comment: isBase64 ? "base64-encoded binary body" : (e.requestBodyTruncated ? "truncated" : nil)
            )
        }

        var content = Content(size: e.kind == .tunnel ? e.bytesDown : e.responseBodySize,
                              mimeType: e.responseHeaders?["Content-Type"] ?? "x-unknown")
        if let file = e.responseBodyFile, let bytes = bodyLoader(file), !bytes.isEmpty {
            let (text, isBase64) = textOrBase64(bytes)
            content.text = text
            content.encoding = isBase64 ? "base64" : nil
            var notes: [String] = []
            if e.responseBodyTruncated { notes.append("truncated to capture limit") }
            if !e.responseBodyDecoded, let enc = e.responseHeaders?["Content-Encoding"] { notes.append("still \(enc)-encoded") }
            content.comment = notes.isEmpty ? nil : notes.joined(separator: "; ")
        }

        let requestHeaders = e.requestHeaders.map { NameValue(name: $0.name, value: $0.value) }
        let responseHeaders = (e.responseHeaders ?? HTTPHeaders()).map { NameValue(name: $0.name, value: $0.value) }

        var comments: [String] = []
        if e.kind == .tunnel { comments.append("Encrypted tunnel (not decrypted): \(e.bytesUp) bytes up, \(e.bytesDown) bytes down") }
        if let note = e.note { comments.append(note) }
        if let error = e.error { comments.append("Error: \(error)") }
        if e.redacted { comments.append("Sensitive values redacted") }

        return Entry(
            startedDateTime: dateFormatter.string(from: started),
            time: send + wait + receive,
            request: Request(
                method: e.method,
                url: url,
                httpVersion: e.httpVersion,
                cookies: cookies(fromRequest: e.requestHeaders),
                headers: requestHeaders,
                queryString: e.queryItems.map { NameValue(name: $0.name, value: $0.value) },
                postData: requestBody,
                headersSize: -1,
                bodySize: e.kind == .tunnel ? e.bytesUp : e.requestBodySize
            ),
            response: Response(
                status: e.statusCode ?? 0,
                statusText: e.statusText ?? (e.error ?? ""),
                httpVersion: e.responseHTTPVersion ?? e.httpVersion,
                cookies: [],
                headers: responseHeaders,
                content: content,
                redirectURL: e.responseHeaders?["Location"] ?? "",
                headersSize: -1,
                bodySize: e.kind == .tunnel ? e.bytesDown : e.responseBodySize
            ),
            timings: Timings(send: send, wait: wait, receive: receive),
            comment: comments.isEmpty ? nil : comments.joined(separator: " | ")
        )
    }

    static func cookies(fromRequest headers: HTTPHeaders) -> [NameValue] {
        headers.values(for: "Cookie").flatMap { $0.split(separator: ";") }.compactMap { part in
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            guard let eq = trimmed.firstIndex(of: "=") else { return nil }
            return NameValue(name: String(trimmed[trimmed.startIndex..<eq]), value: String(trimmed[trimmed.index(after: eq)...]))
        }
    }

    static func textOrBase64(_ bytes: [UInt8]) -> (String, Bool) {
        if let text = String(bytes: bytes, encoding: .utf8), BodyFormat.looksLikeText(bytes) {
            return (text, false)
        }
        return (Data(bytes).base64EncodedString(), true)
    }
}

public enum CurlExporter {
    public static func command(for e: CapturedExchange, body: [UInt8]?) -> String {
        var parts = ["curl"]
        if e.method != "GET" || (body?.isEmpty == false && e.method == "GET") {
            parts.append("-X \(quote(e.method))")
        }
        parts.append(quote(e.url))
        let skip: Set<String> = ["content-length", "host", "connection", "proxy-connection", "accept-encoding", "transfer-encoding"]
        for field in e.requestHeaders where !skip.contains(field.name.lowercased()) {
            parts.append("-H \(quote("\(field.name): \(field.value)"))")
        }
        if e.requestHeaders["Accept-Encoding"] != nil { parts.append("--compressed") }
        if let body, !body.isEmpty {
            if let text = String(bytes: body, encoding: .utf8) {
                parts.append("--data-raw \(quote(text))")
            } else {
                parts.append("--data-binary @body.bin  # binary body not inlined")
            }
        }
        return parts.joined(separator: " \\\n  ")
    }

    static func quote(_ s: String) -> String {
        "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
