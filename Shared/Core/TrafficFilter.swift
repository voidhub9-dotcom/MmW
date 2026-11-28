import Foundation

/// Filter + search over captured traffic.
///
/// Search syntax (whitespace-separated, all terms must match, case-insensitive):
///   `host:api.example.com`  host contains
///   `method:post`           exact method
///   `status:404`, `status:4xx`
///   `type:json`             response MIME type contains
///   `-term`                 exclude exchanges whose URL contains `term`
///   anything else           URL, method, status, MIME type or error contains
public struct TrafficFilter: Equatable, Sendable {
    public var searchText: String
    public var methods: Set<String>
    public var statusClasses: Set<StatusClass>
    public var kinds: Set<CapturedExchange.Kind>
    public var host: String?

    public init(searchText: String = "", methods: Set<String> = [], statusClasses: Set<StatusClass> = [],
                kinds: Set<CapturedExchange.Kind> = [], host: String? = nil) {
        self.searchText = searchText
        self.methods = methods
        self.statusClasses = statusClasses
        self.kinds = kinds
        self.host = host
    }

    public var isActive: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty || !methods.isEmpty
            || !statusClasses.isEmpty || !kinds.isEmpty || host != nil
    }

    public var activeFilterCount: Int {
        methods.count + statusClasses.count + kinds.count + (host == nil ? 0 : 1)
    }

    public func apply(_ entries: [CapturedExchange]) -> [CapturedExchange] {
        guard isActive else { return entries }
        let terms = Self.tokenize(searchText)
        return entries.filter { matches($0, terms: terms) }
    }

    public func matches(_ e: CapturedExchange) -> Bool {
        matches(e, terms: Self.tokenize(searchText))
    }

    private func matches(_ e: CapturedExchange, terms: [String]) -> Bool {
        if !methods.isEmpty, !methods.contains(e.method.uppercased()) { return false }
        if !kinds.isEmpty, !kinds.contains(e.kind) { return false }
        if !statusClasses.isEmpty {
            guard let cls = e.statusClass, statusClasses.contains(cls) else { return false }
        }
        if let host, e.host.lowercased() != host.lowercased() { return false }
        for term in terms where !Self.matchTerm(term, e) { return false }
        return true
    }

    static func tokenize(_ text: String) -> [String] {
        text.lowercased().split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" }).map(String.init)
    }

    static func matchTerm(_ term: String, _ e: CapturedExchange) -> Bool {
        if term.hasPrefix("-"), term.count > 1 {
            return !e.url.lowercased().contains(term.dropFirst())
        }
        if let colon = term.firstIndex(of: ":"), colon != term.startIndex {
            let key = term[term.startIndex..<colon]
            let value = String(term[term.index(after: colon)...])
            switch key {
            case "host": return e.host.lowercased().contains(value)
            case "method": return e.method.lowercased() == value
            case "type": return (e.mimeType ?? "").contains(value)
            case "status":
                guard let code = e.statusCode else { return value == "failed" && e.error != nil }
                if value.count == 3, value.hasSuffix("xx"), let first = value.first, let digit = first.wholeNumberValue {
                    return code / 100 == digit
                }
                return String(code) == value
            default:
                break // fall through to plain text match (e.g. "localhost:8080")
            }
        }
        let haystack = [
            e.url.lowercased(),
            e.method.lowercased(),
            e.statusCode.map(String.init) ?? "",
            e.mimeType ?? "",
            e.error?.lowercased() ?? ""
        ]
        return haystack.contains { $0.contains(term) }
    }
}
