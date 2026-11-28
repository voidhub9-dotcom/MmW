import Foundation

/// Host pattern: `example.com` (exact), `*.example.com` (the domain and all subdomains), `*` (everything).
public struct HostPattern: Equatable, Hashable, Codable, Sendable {
    public let raw: String

    public init(_ raw: String) {
        self.raw = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    public var isValid: Bool {
        if raw == "*" { return true }
        let body = raw.hasPrefix("*.") ? String(raw.dropFirst(2)) : raw
        guard !body.isEmpty, body.count <= 253, !body.hasPrefix("."), !body.hasSuffix(".") else { return false }
        return body.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "." || $0 == ":") }
    }

    public func matches(_ host: String) -> Bool {
        let h = host.lowercased()
        if raw == "*" { return true }
        if raw.hasPrefix("*.") {
            let base = String(raw.dropFirst(2))
            return h == base || h.hasSuffix("." + base)
        }
        return h == raw
    }
}

public struct HostList: Equatable, Sendable {
    public let patterns: [HostPattern]

    public init(_ patterns: [String]) {
        self.patterns = patterns.map(HostPattern.init).filter(\.isValid)
    }

    public func contains(_ host: String) -> Bool {
        patterns.contains { $0.matches(host) }
    }
}

/// Hosts that RocketProxy never decrypts, regardless of user configuration. Traffic to them
/// is relayed as an opaque tunnel: only host, port and byte counts are recorded, and nothing
/// is altered. This keeps Apple account/App Store/iCloud traffic and payment or billing
/// providers out of TLS interception entirely.
public enum BuiltInPolicy {
    public static let neverDecrypt: HostList = HostList([
        // Apple: App Store, In-App Purchase, iCloud, Apple ID, push, device services
        "*.apple.com", "*.icloud.com", "*.icloud-content.com", "*.mzstatic.com",
        "*.itunes.com", "*.apple-cloudkit.com", "*.cdn-apple.com", "*.apple.news",
        "*.appstore.com", "*.me.com", "*.push.apple.com", "*.apple-dns.net",
        // Google billing, Google Pay and account sign-in
        "play.googleapis.com", "*.play.google.com", "pay.google.com", "payments.google.com",
        "accounts.google.com",
        // Payment processors and wallets
        "*.paypal.com", "*.paypalobjects.com", "*.braintreegateway.com", "*.braintree-api.com",
        "*.stripe.com", "*.stripe.network", "*.adyen.com", "*.adyenpayments.com",
        "*.klarna.com", "*.squareup.com", "*.checkout.com", "*.worldpay.com",
        "*.authorize.net", "*.revenuecat.com", "*.recurly.com", "*.chargebee.com",
        "*.paddle.com", "*.venmo.com", "*.cash.app", "*.affirm.com", "*.afterpay.com"
    ])

    public static let localCertificateHost = "rocketproxy.cert"
}

public enum InterceptionDecision: Equatable, Sendable {
    case decrypt
    case passthrough(reason: String)
}

public enum InterceptionPolicy {
    public static func decide(
        host: String,
        configuration: ProxyConfiguration,
        autoBypassed: Set<String>,
        certificateAuthorityReady: Bool
    ) -> InterceptionDecision {
        guard configuration.decryptHTTPS else {
            return .passthrough(reason: "HTTPS decryption is turned off")
        }
        if BuiltInPolicy.neverDecrypt.contains(host) {
            return .passthrough(reason: "Protected host (Apple, billing or payment): never decrypted")
        }
        guard HostList(configuration.decryptHosts).contains(host) else {
            return .passthrough(reason: "Host is not on the decryption allow-list")
        }
        if autoBypassed.contains(host.lowercased()) {
            return .passthrough(reason: "Client previously rejected the RocketProxy certificate (untrusted CA or certificate pinning)")
        }
        guard certificateAuthorityReady else {
            return .passthrough(reason: "No RocketProxy CA has been generated")
        }
        return .decrypt
    }
}
