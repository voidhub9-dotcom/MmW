import XCTest
@testable import RocketCore

final class StorageAndHARTests: XCTestCase {
    var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("rp-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    func makeExchange() -> CapturedExchange {
        var e = CapturedExchange(kind: .https, startedAt: Date(timeIntervalSince1970: 1_700_000_000.123), method: "POST",
                                 scheme: "https", host: "api.example.com", port: 443, path: "/login?token=abc&page=1")
        e.requestHeaders = HTTPHeaders([("Content-Type", "application/json"), ("Authorization", "Bearer secret")])
        e.requestSentAt = e.startedAt.addingTimeInterval(0.01)
        e.responseStartedAt = e.startedAt.addingTimeInterval(0.1)
        e.completedAt = e.startedAt.addingTimeInterval(0.15)
        e.statusCode = 200
        e.statusText = "OK"
        e.responseHTTPVersion = "HTTP/1.1"
        e.responseHeaders = HTTPHeaders([("Content-Type", "application/json"), ("Set-Cookie", "s=1")])
        e.requestBodySize = 30
        e.responseBodySize = 20
        return e
    }

    func testRecorderRedactsAndReaderTails() throws {
        let layout = TrafficLogLayout(root: tempDir.appendingPathComponent("Traffic"))
        let recorder = TrafficRecorder(layout: layout)
        let reader = TrafficLogReader(layout: layout)
        XCTAssertEqual(reader.readNew().entries.count, 0)

        let e = makeExchange()
        recorder.record(e, requestBody: Array(#"{"user":"u","password":"p"}"#.utf8),
                        responseBody: Array(#"{"access_token":"t"}"#.utf8), redact: true)
        recorder.flush()

        let first = reader.readNew()
        XCTAssertEqual(first.entries.count, 1)
        let stored = try XCTUnwrap(first.entries.first)
        XCTAssertTrue(stored.redacted)
        XCTAssertEqual(stored.requestHeaders["Authorization"], "Bearer <redacted>")
        XCTAssertEqual(stored.path, "/login?token=%3Credacted%3E&page=1")
        XCTAssertEqual(stored.startedAt.timeIntervalSince1970, e.startedAt.timeIntervalSince1970, accuracy: 0.001)
        let req = String(decoding: try XCTUnwrap(reader.loadBody(try XCTUnwrap(stored.requestBodyFile))), as: UTF8.self)
        XCTAssertFalse(req.contains("\"p\""))
        XCTAssertTrue(req.contains("<redacted>"))
        let res = String(decoding: try XCTUnwrap(reader.loadBody(try XCTUnwrap(stored.responseBodyFile))), as: UTF8.self)
        XCTAssertFalse(res.contains("\"t\""))

        // Incremental: only the new line comes back.
        recorder.record(makeExchange(), requestBody: nil, responseBody: nil, redact: false)
        recorder.flush()
        let second = reader.readNew()
        XCTAssertEqual(second.entries.count, 1)
        XCTAssertFalse(second.reset)
        XCTAssertEqual(second.entries.first?.requestHeaders["Authorization"], "Bearer secret")

        recorder.clear()
        let afterClear = reader.readNew()
        XCTAssertTrue(afterClear.reset)
        XCTAssertEqual(afterClear.entries.count, 0)
        XCTAssertNil(reader.loadBody("../../etc/passwd"))
    }

    func testRecorderDecodesBodies() throws {
        let layout = TrafficLogLayout(root: tempDir.appendingPathComponent("Traffic"))
        let recorder = TrafficRecorder(layout: layout, decoder: { bytes, encoding, _ in
            encoding == "x-test" ? bytes.reversed() : nil
        })
        var e = makeExchange()
        e.responseHeaders = HTTPHeaders([("Content-Type", "text/plain"), ("Content-Encoding", "x-test")])
        recorder.record(e, requestBody: nil, responseBody: Array("cba".utf8), redact: true)
        // Undecodable encoding with redaction on: body must not be stored.
        var e2 = makeExchange()
        e2.responseHeaders = HTTPHeaders([("Content-Type", "application/json"), ("Content-Encoding", "zstd")])
        recorder.record(e2, requestBody: nil, responseBody: [1, 2, 3], redact: true)
        recorder.flush()
        let entries = TrafficLogReader(layout: layout).readNew().entries
        XCTAssertEqual(entries.count, 2)
        XCTAssertTrue(entries[0].responseBodyDecoded)
        XCTAssertEqual(TrafficLogReader(layout: layout).loadBody(entries[0].responseBodyFile!), Array("abc".utf8))
        XCTAssertNil(entries[1].responseBodyFile)
        XCTAssertNotNil(entries[1].note)
    }

    func testReaderHandlesPartialLines() throws {
        let layout = TrafficLogLayout(root: tempDir)
        let data = try TrafficLogLayout.makeEncoder().encode(makeExchange())
        try data.prefix(10).write(to: layout.entriesFile)
        let reader = TrafficLogReader(layout: layout)
        XCTAssertEqual(reader.readNew().entries.count, 0)
        let handle = try FileHandle(forWritingTo: layout.entriesFile)
        try handle.seekToEnd()
        try handle.write(contentsOf: data.dropFirst(10) + Data([0x0A]))
        try handle.close()
        XCTAssertEqual(reader.readNew().entries.count, 1)
    }

    func testHARExport() throws {
        var e = makeExchange()
        e.requestBodyFile = "req"
        e.responseBodyFile = "res"
        var tunnel = CapturedExchange(kind: .tunnel, startedAt: Date(timeIntervalSince1970: 1_700_000_001), method: "CONNECT",
                                      scheme: "https", host: "opaque.net", port: 443, path: "")
        tunnel.bytesUp = 100
        tunnel.bytesDown = 2000
        tunnel.completedAt = tunnel.startedAt.addingTimeInterval(1)
        let bodies: [String: [UInt8]] = ["req": Array(#"{"a":1}"#.utf8), "res": [0x00, 0xFF, 0x10]]
        let data = try HARExporter.export([tunnel, e], creatorVersion: "1.0") { bodies[$0] }
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let log = try XCTUnwrap(root["log"] as? [String: Any])
        XCTAssertEqual(log["version"] as? String, "1.2")
        let entries = try XCTUnwrap(log["entries"] as? [[String: Any]])
        XCTAssertEqual(entries.count, 2)
        let first = entries[0]
        XCTAssertEqual(first["startedDateTime"] as? String, "2023-11-14T22:13:20.123Z")
        let request = try XCTUnwrap(first["request"] as? [String: Any])
        XCTAssertEqual(request["url"] as? String, "https://api.example.com/login?token=abc&page=1")
        XCTAssertEqual((request["postData"] as? [String: Any])?["text"] as? String, #"{"a":1}"#)
        let query = try XCTUnwrap(request["queryString"] as? [[String: String]])
        XCTAssertEqual(query.first?["name"], "token")
        let content = try XCTUnwrap((first["response"] as? [String: Any])?["content"] as? [String: Any])
        XCTAssertEqual(content["encoding"] as? String, "base64")
        XCTAssertEqual(content["text"] as? String, "AP8Q")
        XCTAssertEqual(first["time"] as? Double ?? 0, 150, accuracy: 0.5)
        let second = entries[1]
        XCTAssertEqual((second["request"] as? [String: Any])?["method"] as? String, "CONNECT")
    }

    func testConfigurationStoreRoundTrip() throws {
        let store = ConfigurationStore(fileURL: tempDir.appendingPathComponent("configs.json"))
        var set = store.load()
        XCTAssertEqual(set.configurations.count, 1)
        var second = ProxyConfiguration(name: "Staging", port: 9191, decryptHTTPS: true, decryptHosts: ["*.staging.dev"])
        set.upsert(second)
        set.activeID = second.id
        try store.save(set)
        let loaded = store.load()
        XCTAssertEqual(loaded, set)
        XCTAssertEqual(loaded.active.name, "Staging")
        second.port = 80
        XCTAssertFalse(second.validationErrors.isEmpty)
        var s2 = loaded
        s2.remove(id: second.id)
        XCTAssertEqual(s2.configurations.count, 1)
        s2.remove(id: s2.configurations[0].id)
        XCTAssertEqual(s2.configurations.count, 1, "last profile cannot be removed")
    }
}
