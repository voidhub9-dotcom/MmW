import XCTest
@testable import RocketCore

/// Structural DER checks always run. The end-to-end check (sign TBS with real keys and verify the
/// chain + hostname with OpenSSL) runs wherever an `openssl` binary is available.
final class X509Tests: XCTestCase {
    func testDERPrimitives() {
        XCTAssertEqual(DER.length(0x7F), [0x7F])
        XCTAssertEqual(DER.length(0x80), [0x81, 0x80])
        XCTAssertEqual(DER.length(0x1234), [0x82, 0x12, 0x34])
        XCTAssertEqual(DER.integer(0), [0x02, 0x01, 0x00])
        XCTAssertEqual(DER.integer(128), [0x02, 0x02, 0x00, 0x80])
        XCTAssertEqual(DER.integer([0x00, 0x00, 0x7F]), [0x02, 0x01, 0x7F])
        XCTAssertEqual(DER.oid("1.2.840.10045.4.3.2"), [0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x04, 0x03, 0x02])
        XCTAssertEqual(DER.oid("2.5.29.17"), [0x06, 0x03, 0x55, 0x1D, 0x11])
        XCTAssertEqual(DER.time(Date(timeIntervalSince1970: 0)), [0x17, 0x0D] + Array("700101000000Z".utf8))
        XCTAssertEqual(DER.time(Date(timeIntervalSince1970: 2_556_144_000)), [0x18, 0x0F] + Array("20510101000000Z".utf8))
    }

    func testKeyUsageBits() {
        XCTAssertEqual(X509Extension.keyUsage([.keyCertSign, .cRLSign]).value, [0x03, 0x02, 0x01, 0x06])
        XCTAssertEqual(X509Extension.keyUsage([.digitalSignature]).value, [0x03, 0x02, 0x07, 0x80])
        XCTAssertEqual(X509Extension.keyUsage([.digitalSignature, .keyCertSign, .cRLSign]).value, [0x03, 0x02, 0x01, 0x86])
    }

    func testIPAddressSAN() {
        XCTAssertEqual(IPAddressBytes.parse("192.168.1.10"), [192, 168, 1, 10])
        XCTAssertEqual(IPAddressBytes.parse("::1")?.count, 16)
        XCTAssertNil(IPAddressBytes.parse("example.com"))
    }

    // MARK: - OpenSSL end-to-end

    func testCertificatesVerifyWithOpenSSL() throws {
        // macOS ships LibreSSL as /usr/bin/openssl, which lacks -verify_hostname; require real OpenSSL.
        func isOpenSSL(_ path: String) -> Bool {
            guard FileManager.default.isExecutableFile(atPath: path) else { return false }
            let p = Process()
            p.executableURL = URL(fileURLWithPath: path)
            p.arguments = ["version"]
            let out = Pipe()
            p.standardOutput = out
            p.standardError = Pipe()
            guard (try? p.run()) != nil else { return false }
            let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            p.waitUntilExit()
            return text.hasPrefix("OpenSSL")
        }
        let candidates = ["/opt/homebrew/opt/openssl@3/bin/openssl", "/usr/local/opt/openssl@3/bin/openssl",
                          "/opt/homebrew/bin/openssl", "/usr/local/bin/openssl", "/usr/bin/openssl"]
        guard let openssl = candidates.first(where: isOpenSSL) else {
            throw XCTSkip("OpenSSL (not LibreSSL) not available")
        }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("rp-x509-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        func path(_ name: String) -> String { dir.appendingPathComponent(name).path }

        @discardableResult
        func run(_ args: [String]) throws -> Data {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: openssl)
            p.arguments = args
            let out = Pipe(), err = Pipe()
            p.standardOutput = out
            p.standardError = err
            try p.run()
            let data = out.fileHandleForReading.readDataToEndOfFile()
            let errData = err.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            if p.terminationStatus != 0 {
                XCTFail("openssl \(args.joined(separator: " ")) failed: \(String(decoding: errData, as: UTF8.self))")
            }
            return data
        }

        func makeKey(_ name: String) throws -> [UInt8] {
            try run(["ecparam", "-name", "prime256v1", "-genkey", "-noout", "-out", path("\(name).key")])
            let spki = try run(["ec", "-in", path("\(name).key"), "-pubout", "-outform", "DER"])
            // DER SPKI for P-256 ends with the 65-byte uncompressed point.
            return Array(spki.suffix(65))
        }

        func sign(_ tbs: [UInt8], with key: String) throws -> [UInt8] {
            try Data(tbs).write(to: URL(fileURLWithPath: path("tbs.bin")))
            return Array(try run(["dgst", "-sha256", "-sign", path("\(key).key"), path("tbs.bin")]))
        }

        let caPoint = try makeKey("ca")
        let leafPoint = try makeKey("leaf")
        let caKeyID = Array(repeating: UInt8(0x11), count: 20)
        let caName = DistinguishedName(commonName: "RocketProxy Test CA", organization: "RocketProxy", organizationalUnit: "Local debugging")
        let now = Date()

        let caSPKI = X509Builder.ecP256SubjectPublicKeyInfo(uncompressedPoint: caPoint)
        let caTBS = X509Builder.tbsCertificate(
            serial: X509Builder.randomSerial(), issuer: caName, subject: caName,
            notBefore: now.addingTimeInterval(-86400), notAfter: now.addingTimeInterval(86400 * 365 * 2),
            subjectPublicKeyInfo: caSPKI, extensions: X509Builder.caExtensions(keyID: caKeyID))
        let caDER = X509Builder.certificate(tbs: caTBS, signature: try sign(caTBS, with: "ca"))
        try X509Builder.pem(caDER).write(toFile: path("ca.pem"), atomically: true, encoding: .utf8)
        let caSubject = try XCTUnwrap(X509Reader.subjectDER(ofCertificate: caDER))
        XCTAssertEqual(caSubject, caName.der)

        for host in ["api.example.com", "127.0.0.1"] {
            let leafTBS = X509Builder.tbsCertificate(
                serial: X509Builder.randomSerial(), issuerDER: caSubject, subject: DistinguishedName(commonName: host),
                notBefore: now.addingTimeInterval(-86400), notAfter: now.addingTimeInterval(86400 * 365),
                subjectPublicKeyInfo: X509Builder.ecP256SubjectPublicKeyInfo(uncompressedPoint: leafPoint),
                extensions: X509Builder.leafExtensions(host: host, issuerKeyID: caKeyID))
            let leafDER = X509Builder.certificate(tbs: leafTBS, signature: try sign(leafTBS, with: "ca"))
            try X509Builder.pem(leafDER).write(toFile: path("leaf.pem"), atomically: true, encoding: .utf8)

            let hostFlag = IPAddressBytes.parse(host) == nil ? "-verify_hostname" : "-verify_ip"
            let verify = String(decoding: try run(["verify", "-x509_strict", "-purpose", "sslserver", hostFlag, host,
                                                   "-CAfile", path("ca.pem"), path("leaf.pem")]), as: UTF8.self)
            XCTAssertTrue(verify.contains("OK"), verify)
            let text = String(decoding: try run(["x509", "-in", path("leaf.pem"), "-noout", "-text"]), as: UTF8.self)
            XCTAssertTrue(text.contains("TLS Web Server Authentication"))
            XCTAssertTrue(text.contains("CA:FALSE"))
        }
        let caText = String(decoding: try run(["x509", "-in", path("ca.pem"), "-noout", "-text"]), as: UTF8.self)
        XCTAssertTrue(caText.contains("CA:TRUE"))
        XCTAssertTrue(caText.contains("Certificate Sign"))
    }
}
