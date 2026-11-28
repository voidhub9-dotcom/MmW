import Foundation

/// Masks credentials and token-like values in the *recorded copy* of traffic.
/// Forwarded bytes are never modified; redaction happens before anything touches disk.
public enum Redactor {
    public static let placeholder = "<redacted>"

    public static let sensitiveHeaders: Set<String> = [
        "authorization", "proxy-authorization", "cookie", "set-cookie", "x-api-key", "api-key",
        "x-auth-token", "x-access-token", "x-refresh-token", "x-csrf-token", "x-xsrf-token",
        "x-amz-security-token", "x-goog-api-key", "x-session-token", "x-firebase-appcheck"
    ]

    /// Key fragments that mark a field as sensitive (compared after removing non-alphanumerics).
    static let sensitiveKeyFragments = [
        "password", "passwd", "passphrase", "secret", "token", "apikey", "authorization",
        "sessionid", "cookie", "creditcard", "cardnumber", "privatekey", "signature", "jwt", "bearer"
    ]
    /// Short keys that are only sensitive as an exact match.
    static let sensitiveExactKeys: Set<String> = ["pin", "otp", "ssn", "cvv", "cvc", "auth", "pwd", "pass", "code", "sid", "key"]

    public static func isSensitiveKey(_ key: String) -> Bool {
        let normalized = String(key.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
        if sensitiveExactKeys.contains(normalized) { return true }
        return sensitiveKeyFragments.contains { normalized.contains($0) }
    }

    public static func redactHeaders(_ headers: HTTPHeaders) -> (HTTPHeaders, Bool) {
        var changed = false
        var copy = headers
        copy.mapValues { field in
            guard sensitiveHeaders.contains(field.name.lowercased()) || isSensitiveKey(field.name) else { return field.value }
            changed = true
            if field.name.lowercased() == "authorization" || field.name.lowercased() == "proxy-authorization",
               let space = field.value.firstIndex(of: " ") {
                return String(field.value[field.value.startIndex..<space]) + " " + placeholder
            }
            if field.name.lowercased() == "cookie" || field.name.lowercased() == "set-cookie" {
                return redactCookie(field.value)
            }
            return placeholder
        }
        return (copy, changed)
    }

    /// Keeps cookie names (useful for debugging) and attributes, masks values.
    static func redactCookie(_ value: String) -> String {
        value.split(separator: ";", omittingEmptySubsequences: false).enumerated().map { index, part in
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            guard let eq = trimmed.firstIndex(of: "=") else { return trimmed }
            let name = trimmed[trimmed.startIndex..<eq]
            let attributeNames: Set<String> = ["path", "domain", "expires", "max-age", "samesite", "priority"]
            if index > 0, attributeNames.contains(name.lowercased()) { return trimmed }
            return "\(name)=\(placeholder)"
        }.joined(separator: "; ")
    }

    /// Redacts sensitive query parameter values in an origin-form path.
    public static func redactPath(_ path: String) -> (String, Bool) {
        guard let q = path.firstIndex(of: "?") else { return (path, false) }
        let base = path[path.startIndex..<q]
        let (query, changed) = redactFormEncoded(String(path[path.index(after: q)...]))
        return (changed ? base + "?" + query : path, changed)
    }

    public static func redactFormEncoded(_ text: String) -> (String, Bool) {
        var changed = false
        let pairs = text.split(separator: "&", omittingEmptySubsequences: false).map { pair -> String in
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            let rawKey = String(parts[0])
            let key = rawKey.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? rawKey
            guard parts.count == 2, isSensitiveKey(key) else { return String(pair) }
            changed = true
            return rawKey + "=" + "%3Credacted%3E"
        }
        return (pairs.joined(separator: "&"), changed)
    }

    /// Redacts JSON and form bodies. Other content types are returned unchanged.
    public static func redactBody(_ body: [UInt8], contentType: String?) -> ([UInt8], Bool) {
        guard !body.isEmpty else { return (body, false) }
        let type = contentType?.lowercased() ?? ""
        if type.contains("json") || (type.isEmpty && (body.first == UInt8(ascii: "{") || body.first == UInt8(ascii: "["))) {
            return redactJSON(body)
        }
        if type.contains("x-www-form-urlencoded") {
            guard let text = String(bytes: body, encoding: .utf8) else { return (body, false) }
            let (redacted, changed) = redactFormEncoded(text)
            return changed ? (Array(redacted.utf8), true) : (body, false)
        }
        return (body, false)
    }

    static func redactJSON(_ body: [UInt8]) -> ([UInt8], Bool) {
        guard let object = try? JSONSerialization.jsonObject(with: Data(body), options: [.fragmentsAllowed]) else {
            return (body, false)
        }
        var changed = false
        let redacted = redactJSONValue(object, changed: &changed)
        guard changed,
              JSONSerialization.isValidJSONObject(redacted),
              let data = try? JSONSerialization.data(withJSONObject: redacted, options: [.fragmentsAllowed, .sortedKeys]) else {
            return (body, false)
        }
        return (Array(data), true)
    }

    private static func redactJSONValue(_ value: Any, changed: inout Bool) -> Any {
        if let dict = value as? [String: Any] {
            var out: [String: Any] = [:]
            for (key, child) in dict {
                if isSensitiveKey(key), !(child is [String: Any]), !(child is [Any]), !(child is NSNull) {
                    out[key] = placeholder
                    changed = true
                } else {
                    out[key] = redactJSONValue(child, changed: &changed)
                }
            }
            return out
        }
        if let array = value as? [Any] {
            return array.map { redactJSONValue($0, changed: &changed) }
        }
        return value
    }
}
