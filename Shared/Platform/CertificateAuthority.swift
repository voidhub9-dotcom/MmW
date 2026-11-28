import CryptoKit
import Foundation
import Security

enum CertificateAuthorityError: LocalizedError {
    case keychain(OSStatus, String)
    case keyGeneration(String)
    case signing(String)
    case notGenerated
    case invalidCertificate
    case identityNotFound(String)

    var errorDescription: String? {
        switch self {
        case .keychain(let status, let context):
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "OSStatus \(status)"
            return "Keychain error while \(context): \(message)"
        case .keyGeneration(let message): return "Key generation failed: \(message)"
        case .signing(let message): return "Certificate signing failed: \(message)"
        case .notGenerated: return "No RocketProxy CA has been generated yet."
        case .invalidCertificate: return "The generated certificate could not be parsed by the Security framework."
        case .identityNotFound(let host): return "Could not load the TLS identity for \(host) from the keychain."
        }
    }
}

/// Local certificate authority used only for hosts the user explicitly allows.
///
/// * The CA private key is a P-256 key created inside the keychain on this device, marked
///   "this device only", and is never exported. The app and the tunnel extension share it via the
///   App Group keychain access group.
/// * Leaf certificates (1 year, SAN = host, EKU serverAuth) are issued on demand and share one
///   leaf key, also kept in the keychain, so Network.framework can use them as SecIdentity.
final class CertificateAuthority: @unchecked Sendable {
    struct Summary: Codable, Equatable {
        var commonName: String
        var createdAt: Date
        var notBefore: Date
        var notAfter: Date
        var sha256Fingerprint: String
    }

    private struct LoadedCA {
        let key: SecKey
        let der: [UInt8]
        let keyID: [UInt8]
        /// Subject Name of the CA certificate, byte-for-byte, used as the leaf issuer.
        let subjectDER: [UInt8]
    }

    static let caKeyTag = "com.rocketproxy.ca.private-key"
    static let leafKeyTag = "com.rocketproxy.leaf.private-key"
    static let service = "com.rocketproxy.ca"
    static let certificateAccount = "ca-certificate-der"
    static let summaryAccount = "ca-summary-json"
    static let leafLabelPrefix = "RocketProxy Leaf "
    static let maxCachedIdentities = 256

    let accessGroup: String?
    private let lock = NSLock()
    private var loadedCA: LoadedCA?
    private var identityCache: [String: SecIdentity] = [:]

    init(accessGroup: String?) {
        self.accessGroup = accessGroup
    }

    // MARK: - Public API

    var isGenerated: Bool {
        (try? readGenericPassword(account: Self.certificateAccount)) != nil && (try? loadKey(tag: Self.caKeyTag)) != nil
    }

    func summary() -> Summary? {
        guard let data = try? readGenericPassword(account: Self.summaryAccount) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return try? decoder.decode(Summary.self, from: data)
    }

    func certificateDER() -> Data? {
        try? readGenericPassword(account: Self.certificateAccount)
    }

    /// Creates a new CA, replacing any existing one (old leaf certificates are removed too).
    func generate() throws {
        lock.lock()
        defer { lock.unlock() }
        try deleteAllLocked()

        let key = try makeKey(tag: Self.caKeyTag)
        let point = try publicPoint(of: key)
        let keyID = Self.keyIdentifier(point)
        let now = Date()
        let stamp = Self.stampFormatter.string(from: now)
        let name = DistinguishedName(
            commonName: "RocketProxy CA \(stamp)",
            organization: "RocketProxy",
            organizationalUnit: "Local debugging - generated on this device"
        )
        let notBefore = now.addingTimeInterval(-86_400)
        let notAfter = now.addingTimeInterval(86_400 * 730)
        let tbs = X509Builder.tbsCertificate(
            serial: X509Builder.randomSerial(),
            issuer: name, subject: name,
            notBefore: notBefore, notAfter: notAfter,
            subjectPublicKeyInfo: X509Builder.ecP256SubjectPublicKeyInfo(uncompressedPoint: point),
            extensions: X509Builder.caExtensions(keyID: keyID)
        )
        let der = X509Builder.certificate(tbs: tbs, signature: try sign(tbs, with: key))
        guard SecCertificateCreateWithData(nil, Data(der) as CFData) != nil else {
            throw CertificateAuthorityError.invalidCertificate
        }
        try storeGenericPassword(account: Self.certificateAccount, data: Data(der))

        let summary = Summary(
            commonName: name.commonName,
            createdAt: now,
            notBefore: notBefore,
            notAfter: notAfter,
            sha256Fingerprint: SHA256.hash(data: Data(der)).map { String(format: "%02X", $0) }.joined(separator: ":")
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        try storeGenericPassword(account: Self.summaryAccount, data: try encoder.encode(summary))
        loadedCA = LoadedCA(key: key, der: der, keyID: keyID, subjectDER: name.der)
    }

    /// Removes the CA key, CA certificate, leaf key and all leaf certificates from the keychain.
    /// The user must still remove the installed profile in Settings (see the in-app guide).
    func delete() throws {
        lock.lock()
        defer { lock.unlock() }
        try deleteAllLocked()
    }

    /// Drops in-memory state so a CA regenerated by the other process is picked up.
    func invalidateCache() {
        lock.lock()
        defer { lock.unlock() }
        loadedCA = nil
        identityCache.removeAll()
    }

    /// Removes leaf certificates left over from earlier runs (they are reissued on demand).
    func purgeLeafCertificates() {
        lock.lock()
        defer { lock.unlock() }
        identityCache.removeAll()
        var query: [String: Any] = [kSecClass as String: kSecClassCertificate]
        applyAccessGroup(&query)
        SecItemDelete(query as CFDictionary)
    }

    /// TLS identity (leaf certificate + key) for `host`, issuing a certificate if needed.
    func identity(for host: String) throws -> SecIdentity {
        lock.lock()
        defer { lock.unlock() }
        let key = host.lowercased()
        if let cached = identityCache[key] { return cached }

        let ca = try loadCALocked()
        let leafKey = try (try? loadKey(tag: Self.leafKeyTag)) ?? makeKey(tag: Self.leafKeyTag)
        let leafPoint = try publicPoint(of: leafKey)
        let der = try issueLeaf(host: key, publicPoint: leafPoint, ca: ca)
        guard let certificate = SecCertificateCreateWithData(nil, Data(der) as CFData) else {
            throw CertificateAuthorityError.invalidCertificate
        }

        let label = Self.leafLabelPrefix + key
        var deleteQuery: [String: Any] = [kSecClass as String: kSecClassCertificate, kSecAttrLabel as String: label]
        applyAccessGroup(&deleteQuery)
        SecItemDelete(deleteQuery as CFDictionary)

        var add: [String: Any] = [
            kSecClass as String: kSecClassCertificate,
            kSecValueRef as String: certificate,
            kSecAttrLabel as String: label,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        applyAccessGroup(&add)
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess || status == errSecDuplicateItem else {
            throw CertificateAuthorityError.keychain(status, "storing the leaf certificate for \(key)")
        }

        let identity = try findIdentity(der: der, label: label, host: key)
        if identityCache.count >= Self.maxCachedIdentities { identityCache.removeAll() }
        identityCache[key] = identity
        return identity
    }

    /// True when iOS trusts certificates issued by this CA, i.e. the profile is installed AND
    /// full trust is enabled in Settings > General > About > Certificate Trust Settings.
    /// Evaluates a throwaway leaf; nothing is written to the keychain. Call off the main thread.
    func isTrustedBySystem() -> Bool {
        lock.lock()
        let caResult = try? loadCALocked()
        lock.unlock()
        guard let ca = caResult else { return false }
        let host = "trust-check.rocketproxy.test"
        let attributes: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits as String: 256]
        var error: Unmanaged<CFError>?
        guard let tempKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error),
              let point = try? publicPoint(of: tempKey),
              let leafDER = try? issueLeaf(host: host, publicPoint: point, ca: ca),
              let leaf = SecCertificateCreateWithData(nil, Data(leafDER) as CFData),
              let caCert = SecCertificateCreateWithData(nil, Data(ca.der) as CFData) else {
            return false
        }
        var trust: SecTrust?
        guard SecTrustCreateWithCertificates([leaf, caCert] as CFArray, SecPolicyCreateSSL(true, host as CFString), &trust) == errSecSuccess,
              let trust else { return false }
        return SecTrustEvaluateWithError(trust, nil)
    }

    // MARK: - Issuing

    private func issueLeaf(host: String, publicPoint: [UInt8], ca: LoadedCA) throws -> [UInt8] {
        let now = Date()
        let tbs = X509Builder.tbsCertificate(
            serial: X509Builder.randomSerial(),
            issuerDER: ca.subjectDER,
            subject: DistinguishedName(commonName: String(host.prefix(64)), organization: "RocketProxy"),
            notBefore: now.addingTimeInterval(-86_400),
            notAfter: now.addingTimeInterval(86_400 * 365),
            subjectPublicKeyInfo: X509Builder.ecP256SubjectPublicKeyInfo(uncompressedPoint: publicPoint),
            extensions: X509Builder.leafExtensions(host: host, issuerKeyID: ca.keyID)
        )
        return X509Builder.certificate(tbs: tbs, signature: try sign(tbs, with: ca.key))
    }

    private func loadCALocked() throws -> LoadedCA {
        if let loadedCA { return loadedCA }
        guard let derData = try readGenericPassword(account: Self.certificateAccount),
              let key = try loadKey(tag: Self.caKeyTag) else {
            throw CertificateAuthorityError.notGenerated
        }
        let point = try publicPoint(of: key)
        let der = Array(derData)
        guard let subject = X509Reader.subjectDER(ofCertificate: der) else {
            throw CertificateAuthorityError.invalidCertificate
        }
        let ca = LoadedCA(key: key, der: der, keyID: Self.keyIdentifier(point), subjectDER: subject)
        loadedCA = ca
        return ca
    }

    private func findIdentity(der: [UInt8], label: String, host: String) throws -> SecIdentity {
        let target = Data(der)
        func search(_ extra: [String: Any]) -> SecIdentity? {
            var query: [String: Any] = [
                kSecClass as String: kSecClassIdentity,
                kSecReturnRef as String: true,
                kSecMatchLimit as String: kSecMatchLimitAll
            ]
            query.merge(extra) { $1 }
            applyAccessGroup(&query)
            var result: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let identities = result as? [SecIdentity] else { return nil }
            for identity in identities {
                var certificate: SecCertificate?
                if SecIdentityCopyCertificate(identity, &certificate) == errSecSuccess,
                   let certificate, SecCertificateCopyData(certificate) as Data == target {
                    return identity
                }
            }
            return nil
        }
        if let identity = search([kSecAttrLabel as String: label]) ?? search([:]) {
            return identity
        }
        throw CertificateAuthorityError.identityNotFound(host)
    }

    // MARK: - Keys

    static func keyIdentifier(_ publicPoint: [UInt8]) -> [UInt8] {
        Array(SHA256.hash(data: Data(publicPoint)).prefix(20))
    }

    private static let stampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f
    }()

    private func makeKey(tag: String) throws -> SecKey {
        var privateAttributes: [String: Any] = [
            kSecAttrIsPermanent as String: true,
            kSecAttrApplicationTag as String: Data(tag.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        var attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits as String: 256
        ]
        if let accessGroup {
            privateAttributes[kSecAttrAccessGroup as String] = accessGroup
            attributes[kSecAttrAccessGroup as String] = accessGroup
        }
        attributes[kSecPrivateKeyAttrs as String] = privateAttributes
        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else {
            let message = error.map { ($0.takeRetainedValue() as Error).localizedDescription } ?? "unknown error"
            throw CertificateAuthorityError.keyGeneration(message)
        }
        return key
    }

    private func loadKey(tag: String) throws -> SecKey? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: Data(tag.utf8),
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
            kSecReturnRef as String: true
        ]
        applyAccessGroup(&query)
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let result else {
            throw CertificateAuthorityError.keychain(status, "loading a private key")
        }
        return (result as! SecKey)
    }

    private func publicPoint(of privateKey: SecKey) throws -> [UInt8] {
        guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
            throw CertificateAuthorityError.keyGeneration("no public key")
        }
        var error: Unmanaged<CFError>?
        guard let data = SecKeyCopyExternalRepresentation(publicKey, &error) as Data? else {
            let message = error.map { ($0.takeRetainedValue() as Error).localizedDescription } ?? "unknown error"
            throw CertificateAuthorityError.keyGeneration(message)
        }
        let bytes = Array(data)
        guard bytes.count == 65, bytes[0] == 0x04 else {
            throw CertificateAuthorityError.keyGeneration("unexpected public key format (\(bytes.count) bytes)")
        }
        return bytes
    }

    private func sign(_ tbs: [UInt8], with key: SecKey) throws -> [UInt8] {
        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(key, .ecdsaSignatureMessageX962SHA256, Data(tbs) as CFData, &error) as Data? else {
            let message = error.map { ($0.takeRetainedValue() as Error).localizedDescription } ?? "unknown error"
            throw CertificateAuthorityError.signing(message)
        }
        return Array(signature)
    }

    // MARK: - Keychain helpers

    private func applyAccessGroup(_ query: inout [String: Any]) {
        if let accessGroup { query[kSecAttrAccessGroup as String] = accessGroup }
    }

    private func storeGenericPassword(account: String, data: Data) throws {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: account
        ]
        applyAccessGroup(&query)
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw CertificateAuthorityError.keychain(status, "storing \(account)") }
    }

    private func readGenericPassword(account: String) throws -> Data? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        applyAccessGroup(&query)
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw CertificateAuthorityError.keychain(status, "reading \(account)") }
        return result as? Data
    }

    private func deleteAllLocked() throws {
        loadedCA = nil
        identityCache.removeAll()
        var queries: [[String: Any]] = [
            [kSecClass as String: kSecClassKey, kSecAttrApplicationTag as String: Data(Self.caKeyTag.utf8)],
            [kSecClass as String: kSecClassKey, kSecAttrApplicationTag as String: Data(Self.leafKeyTag.utf8)],
            [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: Self.service],
            [kSecClass as String: kSecClassCertificate]
        ]
        for index in queries.indices {
            applyAccessGroup(&queries[index])
            let status = SecItemDelete(queries[index] as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else {
                throw CertificateAuthorityError.keychain(status, "deleting CA items")
            }
        }
    }
}
