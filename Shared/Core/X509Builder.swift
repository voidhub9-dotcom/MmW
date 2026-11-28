import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// Minimal DER encoder: exactly what is needed to build X.509 v3 certificates.
public enum DER {
    public static func length(_ n: Int) -> [UInt8] {
        if n < 0x80 { return [UInt8(n)] }
        var bytes: [UInt8] = []
        var v = n
        while v > 0 {
            bytes.insert(UInt8(v & 0xFF), at: 0)
            v >>= 8
        }
        return [0x80 | UInt8(bytes.count)] + bytes
    }

    public static func tlv(_ tag: UInt8, _ content: [UInt8]) -> [UInt8] {
        [tag] + length(content.count) + content
    }

    public static func sequence(_ parts: [[UInt8]]) -> [UInt8] { tlv(0x30, parts.flatMap { $0 }) }
    public static func set(_ parts: [[UInt8]]) -> [UInt8] { tlv(0x31, parts.flatMap { $0 }) }
    public static func boolean(_ v: Bool) -> [UInt8] { [0x01, 0x01, v ? 0xFF : 0x00] }
    public static func octetString(_ bytes: [UInt8]) -> [UInt8] { tlv(0x04, bytes) }
    public static func utf8String(_ s: String) -> [UInt8] { tlv(0x0C, Array(s.utf8)) }
    public static func ia5String(_ s: String) -> [UInt8] { tlv(0x16, Array(s.utf8)) }

    public static func bitString(_ bytes: [UInt8], unusedBits: UInt8 = 0) -> [UInt8] {
        tlv(0x03, [unusedBits] + bytes)
    }

    /// Unsigned big-endian integer.
    public static func integer(_ magnitude: [UInt8]) -> [UInt8] {
        var bytes = Array(magnitude.drop { $0 == 0 })
        if bytes.isEmpty { bytes = [0] }
        if bytes[0] & 0x80 != 0 { bytes.insert(0, at: 0) }
        return tlv(0x02, bytes)
    }

    public static func integer(_ value: Int) -> [UInt8] {
        precondition(value >= 0)
        var bytes: [UInt8] = []
        var v = value
        repeat {
            bytes.insert(UInt8(v & 0xFF), at: 0)
            v >>= 8
        } while v > 0
        return integer(bytes)
    }

    public static func oid(_ dotted: String) -> [UInt8] {
        let arcs = dotted.split(separator: ".").compactMap { UInt64($0) }
        precondition(arcs.count >= 2, "invalid OID \(dotted)")
        var body: [UInt8] = base128(arcs[0] * 40 + arcs[1])
        for arc in arcs.dropFirst(2) { body += base128(arc) }
        return tlv(0x06, body)
    }

    private static func base128(_ value: UInt64) -> [UInt8] {
        var v = value
        var out: [UInt8] = [UInt8(v & 0x7F)]
        v >>= 7
        while v > 0 {
            out.insert(UInt8(v & 0x7F) | 0x80, at: 0)
            v >>= 7
        }
        return out
    }

    /// UTCTime for 1950–2049, GeneralizedTime otherwise (RFC 5280 §4.1.2.5).
    public static func time(_ date: Date) -> [UInt8] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let year = c.year ?? 1970
        let rest = String(format: "%02d%02d%02d%02d%02dZ", c.month ?? 1, c.day ?? 1, c.hour ?? 0, c.minute ?? 0, c.second ?? 0)
        if (1950..<2050).contains(year) {
            return tlv(0x17, Array((String(format: "%02d", year % 100) + rest).utf8))
        }
        return tlv(0x18, Array((String(format: "%04d", year) + rest).utf8))
    }

    public static func explicit(_ tagNumber: UInt8, _ content: [UInt8]) -> [UInt8] {
        tlv(0xA0 | tagNumber, content)
    }

    public static func implicitPrimitive(_ tagNumber: UInt8, _ content: [UInt8]) -> [UInt8] {
        tlv(0x80 | tagNumber, content)
    }
}

public struct DistinguishedName: Equatable, Sendable {
    public var commonName: String
    public var organization: String?
    public var organizationalUnit: String?

    public init(commonName: String, organization: String? = nil, organizationalUnit: String? = nil) {
        self.commonName = commonName
        self.organization = organization
        self.organizationalUnit = organizationalUnit
    }

    public var der: [UInt8] {
        func rdn(_ oid: String, _ value: String) -> [UInt8] {
            DER.set([DER.sequence([DER.oid(oid), DER.utf8String(value)])])
        }
        var rdns: [[UInt8]] = []
        if let organization { rdns.append(rdn("2.5.4.10", organization)) }
        if let organizationalUnit { rdns.append(rdn("2.5.4.11", organizationalUnit)) }
        rdns.append(rdn("2.5.4.3", commonName))
        return DER.sequence(rdns)
    }
}

public struct X509Extension: Sendable {
    public var oid: String
    public var critical: Bool
    public var value: [UInt8]

    public var der: [UInt8] {
        var parts = [DER.oid(oid)]
        if critical { parts.append(DER.boolean(true)) }
        parts.append(DER.octetString(value))
        return DER.sequence(parts)
    }

    public static func basicConstraints(isCA: Bool, pathLength: Int? = nil) -> X509Extension {
        var inner: [[UInt8]] = []
        if isCA {
            inner.append(DER.boolean(true))
            if let pathLength { inner.append(DER.integer(pathLength)) }
        }
        return X509Extension(oid: "2.5.29.19", critical: true, value: DER.sequence(inner))
    }

    public struct KeyUsage: OptionSet, Sendable {
        public let rawValue: UInt16
        public init(rawValue: UInt16) { self.rawValue = rawValue }
        // Bit numbers from RFC 5280 §4.2.1.3, stored as (1 << bitNumber).
        public static let digitalSignature = KeyUsage(rawValue: 1 << 0)
        public static let keyEncipherment = KeyUsage(rawValue: 1 << 2)
        public static let keyCertSign = KeyUsage(rawValue: 1 << 5)
        public static let cRLSign = KeyUsage(rawValue: 1 << 6)
    }

    public static func keyUsage(_ usage: KeyUsage) -> X509Extension {
        // Named-bit BIT STRING: bit 0 is the most significant bit of the first byte.
        var bytes: [UInt8] = [0, 0]
        for bit in 0..<9 where usage.rawValue & (1 << bit) != 0 {
            bytes[bit / 8] |= 0x80 >> UInt8(bit % 8)
        }
        while bytes.count > 1, bytes.last == 0 { bytes.removeLast() }
        var unused: UInt8 = 0
        if let last = bytes.last, last != 0 {
            while (last >> unused) & 1 == 0 { unused += 1 }
        }
        return X509Extension(oid: "2.5.29.15", critical: true, value: DER.bitString(bytes, unusedBits: unused))
    }

    public static func extendedKeyUsageServerAuth() -> X509Extension {
        X509Extension(oid: "2.5.29.37", critical: false, value: DER.sequence([DER.oid("1.3.6.1.5.5.7.3.1")]))
    }

    public static func subjectAltName(host: String) -> X509Extension {
        let name: [UInt8]
        if let ip = IPAddressBytes.parse(host) {
            name = DER.implicitPrimitive(7, ip)
        } else {
            name = DER.implicitPrimitive(2, Array(host.utf8))
        }
        return X509Extension(oid: "2.5.29.17", critical: false, value: DER.sequence([name]))
    }

    public static func subjectKeyIdentifier(_ keyID: [UInt8]) -> X509Extension {
        X509Extension(oid: "2.5.29.14", critical: false, value: DER.octetString(keyID))
    }

    public static func authorityKeyIdentifier(_ keyID: [UInt8]) -> X509Extension {
        X509Extension(oid: "2.5.29.35", critical: false, value: DER.sequence([DER.implicitPrimitive(0, keyID)]))
    }
}

public enum IPAddressBytes {
    public static func parse(_ host: String) -> [UInt8]? {
        var v4 = in_addr()
        if inet_pton(AF_INET, host, &v4) == 1 {
            return withUnsafeBytes(of: &v4) { Array($0) }
        }
        var v6 = in6_addr()
        if inet_pton(AF_INET6, host, &v6) == 1 {
            return withUnsafeBytes(of: &v6) { Array($0) }
        }
        return nil
    }
}

/// Just enough DER reading to pull fields out of a certificate we issued.
public enum X509Reader {
    /// (tag, full TLV range, content range) of the element starting at `offset`.
    static func element(_ b: [UInt8], at offset: Int) -> (tag: UInt8, whole: Range<Int>, content: Range<Int>)? {
        guard offset + 2 <= b.count else { return nil }
        let tag = b[offset]
        var i = offset + 1
        var length = Int(b[i])
        i += 1
        if length & 0x80 != 0 {
            let count = length & 0x7F
            guard count >= 1, count <= 4, i + count <= b.count else { return nil }
            length = 0
            for _ in 0..<count {
                length = (length << 8) | Int(b[i])
                i += 1
            }
        }
        guard i + length <= b.count else { return nil }
        return (tag, offset..<(i + length), i..<(i + length))
    }

    /// The subject Name (raw DER) of a certificate.
    public static func subjectDER(ofCertificate cert: [UInt8]) -> [UInt8]? {
        guard let outer = element(cert, at: 0), outer.tag == 0x30,
              let tbs = element(cert, at: outer.content.lowerBound), tbs.tag == 0x30 else { return nil }
        var cursor = tbs.content.lowerBound
        var index = 0
        // Fields: [0] version (optional), serial, signature, issuer, validity, subject
        if let first = element(cert, at: cursor), first.tag != 0xA0 { index = 1 }
        while cursor < tbs.content.upperBound, let el = element(cert, at: cursor) {
            if index == 5 { return el.tag == 0x30 ? Array(cert[el.whole]) : nil }
            cursor = el.whole.upperBound
            index += 1
        }
        return nil
    }
}

/// Builds ECDSA P-256 / SHA-256 X.509 v3 certificates. Signing is supplied by the caller so the
/// private key never leaves the platform keystore.
public enum X509Builder {
    public static let ecdsaWithSHA256: [UInt8] = DER.sequence([DER.oid("1.2.840.10045.4.3.2")])

    /// SubjectPublicKeyInfo for an uncompressed P-256 point (0x04 || X || Y, 65 bytes).
    public static func ecP256SubjectPublicKeyInfo(uncompressedPoint: [UInt8]) -> [UInt8] {
        precondition(uncompressedPoint.count == 65 && uncompressedPoint[0] == 0x04, "expected uncompressed P-256 point")
        return DER.sequence([
            DER.sequence([DER.oid("1.2.840.10045.2.1"), DER.oid("1.2.840.10045.3.1.7")]),
            DER.bitString(uncompressedPoint)
        ])
    }

    public static func randomSerial() -> [UInt8] {
        var rng = SystemRandomNumberGenerator()
        var bytes = (0..<16).map { _ in UInt8.random(in: 0...255, using: &rng) }
        bytes[0] &= 0x7F
        if bytes[0] == 0 { bytes[0] = 0x01 }
        return bytes
    }

    public static func tbsCertificate(
        serial: [UInt8],
        issuer: DistinguishedName,
        subject: DistinguishedName,
        notBefore: Date,
        notAfter: Date,
        subjectPublicKeyInfo: [UInt8],
        extensions: [X509Extension]
    ) -> [UInt8] {
        tbsCertificate(serial: serial, issuerDER: issuer.der, subject: subject, notBefore: notBefore,
                       notAfter: notAfter, subjectPublicKeyInfo: subjectPublicKeyInfo, extensions: extensions)
    }

    /// `issuerDER` must be the issuing CA's subject Name exactly as encoded in its certificate.
    public static func tbsCertificate(
        serial: [UInt8],
        issuerDER: [UInt8],
        subject: DistinguishedName,
        notBefore: Date,
        notAfter: Date,
        subjectPublicKeyInfo: [UInt8],
        extensions: [X509Extension]
    ) -> [UInt8] {
        var parts: [[UInt8]] = [
            DER.explicit(0, DER.integer(2)),
            DER.integer(serial),
            ecdsaWithSHA256,
            issuerDER,
            DER.sequence([DER.time(notBefore), DER.time(notAfter)]),
            subject.der,
            subjectPublicKeyInfo
        ]
        if !extensions.isEmpty {
            parts.append(DER.explicit(3, DER.sequence(extensions.map(\.der))))
        }
        return DER.sequence(parts)
    }

    /// `signature` is a DER ECDSA-Sig-Value over SHA-256(tbs), as produced by
    /// SecKeyCreateSignature(.ecdsaSignatureMessageX962SHA256) or `openssl dgst -sha256 -sign`.
    public static func certificate(tbs: [UInt8], signature: [UInt8]) -> [UInt8] {
        DER.sequence([tbs, ecdsaWithSHA256, DER.bitString(signature)])
    }

    public static func caExtensions(keyID: [UInt8]) -> [X509Extension] {
        [
            .basicConstraints(isCA: true, pathLength: 0),
            .keyUsage([.keyCertSign, .cRLSign, .digitalSignature]),
            .subjectKeyIdentifier(keyID)
        ]
    }

    public static func leafExtensions(host: String, issuerKeyID: [UInt8]) -> [X509Extension] {
        [
            .basicConstraints(isCA: false),
            .keyUsage([.digitalSignature]),
            .extendedKeyUsageServerAuth(),
            .subjectAltName(host: host),
            .authorityKeyIdentifier(issuerKeyID)
        ]
    }

    /// PEM armour for a DER certificate.
    public static func pem(_ der: [UInt8]) -> String {
        let b64 = Data(der).base64EncodedString()
        var lines: [String] = []
        var index = b64.startIndex
        while index < b64.endIndex {
            let end = b64.index(index, offsetBy: 64, limitedBy: b64.endIndex) ?? b64.endIndex
            lines.append(String(b64[index..<end]))
            index = end
        }
        return "-----BEGIN CERTIFICATE-----\n" + lines.joined(separator: "\n") + "\n-----END CERTIFICATE-----\n"
    }
}
