import XCTest
@testable import RocketCore

final class PolicyAndFormatTests: XCTestCase {
    func testHostPatterns() {
        XCTAssertTrue(HostPattern("*.example.com").matches("api.example.com"))
        XCTAssertTrue(HostPattern("*.example.com").matches("example.com"))
        XCTAssertFalse(HostPattern("*.example.com").matches("badexample.com"))
        XCTAssertTrue(HostPattern("API.example.com").matches("api.EXAMPLE.com"))
        XCTAssertFalse(HostPattern("api.example.com").matches("x.api.example.com"))
        XCTAssertTrue(HostPattern("*").matches("anything"))
        XCTAssertFalse(HostPattern("exa mple.com").isValid)
        XCTAssertFalse(HostPattern("").isValid)
    }

    func testInterceptionPolicy() {
        var config = ProxyConfiguration(decryptHTTPS: true, decryptHosts: ["*.myapi.dev", "*"])
        XCTAssertEqual(InterceptionPolicy.decide(host: "api.myapi.dev", configuration: config, autoBypassed: [], certificateAuthorityReady: true), .decrypt)
        // Protected hosts stay opaque even with a "*" allow-list.
        for host in ["buy.itunes.apple.com", "api.stripe.com", "www.paypal.com", "play.googleapis.com", "p25-ckdatabase.icloud.com"] {
            if case .decrypt = InterceptionPolicy.decide(host: host, configuration: config, autoBypassed: [], certificateAuthorityReady: true) {
                XCTFail("\(host) must never be decrypted")
            }
        }
        if case .decrypt = InterceptionPolicy.decide(host: "api.myapi.dev", configuration: config, autoBypassed: ["api.myapi.dev"], certificateAuthorityReady: true) {
            XCTFail("auto-bypassed host must pass through")
        }
        if case .decrypt = InterceptionPolicy.decide(host: "api.myapi.dev", configuration: config, autoBypassed: [], certificateAuthorityReady: false) {
            XCTFail("no CA, no decryption")
        }
        config.decryptHTTPS = false
        if case .decrypt = InterceptionPolicy.decide(host: "api.myapi.dev", configuration: config, autoBypassed: [], certificateAuthorityReady: true) {
            XCTFail("master switch off")
        }
        config = ProxyConfiguration(decryptHTTPS: true, decryptHosts: ["api.myapi.dev"])
        if case .decrypt = InterceptionPolicy.decide(host: "other.dev", configuration: config, autoBypassed: [], certificateAuthorityReady: true) {
            XCTFail("unlisted host must pass through")
        }
    }

    func testRedactHeaders() {
        let headers = HTTPHeaders([("Authorization", "Bearer abc.def"), ("Cookie", "sid=1; theme=dark"),
                                   ("Set-Cookie", "session=xyz; Path=/; HttpOnly"), ("Accept", "*/*"), ("X-Api-Key", "k")])
        let (r, changed) = Redactor.redactHeaders(headers)
        XCTAssertTrue(changed)
        XCTAssertEqual(r["Authorization"], "Bearer <redacted>")
        XCTAssertEqual(r["Cookie"], "sid=<redacted>; theme=<redacted>")
        XCTAssertEqual(r["Set-Cookie"], "session=<redacted>; Path=/; HttpOnly")
        XCTAssertEqual(r["Accept"], "*/*")
        XCTAssertEqual(r["X-Api-Key"], "<redacted>")
    }

    func testRedactBodiesAndQuery() throws {
        let json = Array(#"{"user":"bob","password":"hunter2","nested":{"access_token":"t","count":3},"items":[{"apiKey":"x"}]}"#.utf8)
        let (out, changed) = Redactor.redactBody(json, contentType: "application/json; charset=utf-8")
        XCTAssertTrue(changed)
        let obj = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(out)) as? [String: Any])
        XCTAssertEqual(obj["user"] as? String, "bob")
        XCTAssertEqual(obj["password"] as? String, "<redacted>")
        XCTAssertEqual((obj["nested"] as? [String: Any])?["access_token"] as? String, "<redacted>")
        XCTAssertEqual((obj["nested"] as? [String: Any])?["count"] as? Int, 3)
        XCTAssertEqual(((obj["items"] as? [Any])?.first as? [String: Any])?["apiKey"] as? String, "<redacted>")

        let untouched = Array(#"{"name":"widget","size":3}"#.utf8)
        XCTAssertEqual(Redactor.redactBody(untouched, contentType: "application/json").0, untouched)

        let form = Array("username=bob&password=p%40ss&remember=1".utf8)
        XCTAssertEqual(String(decoding: Redactor.redactBody(form, contentType: "application/x-www-form-urlencoded").0, as: UTF8.self),
                       "username=bob&password=%3Credacted%3E&remember=1")

        XCTAssertEqual(Redactor.redactPath("/cb?code=123&state=abc&access_token=zzz").0, "/cb?code=%3Credacted%3E&state=abc&access_token=%3Credacted%3E")
        XCTAssertEqual(Redactor.redactPath("/plain?page=2").1, false)
        XCTAssertFalse(Redactor.isSensitiveKey("author"))
        XCTAssertFalse(Redactor.isSensitiveKey("shipping"))
        XCTAssertTrue(Redactor.isSensitiveKey("refresh-token"))
    }

    func testPrettyJSONPreservesOrder() {
        let input = Array(#"{"b":1,"a":[1,2,{}],"s":"x,{y}:\"z\"","e":[]}"#.utf8)
        let pretty = BodyFormat.prettyJSON(input)
        XCTAssertEqual(pretty, """
        {
          "b": 1,
          "a": [
            1,
            2,
            {}
          ],
          "s": "x,{y}:\\"z\\"",
          "e": []
        }
        """)
        XCTAssertNil(BodyFormat.prettyJSON(Array("{nope".utf8)))
    }

    func testBodyKind() {
        XCTAssertEqual(BodyFormat.kind(of: Array("{}".utf8), contentType: "application/json"), .json)
        XCTAssertEqual(BodyFormat.kind(of: Array("<html>".utf8), contentType: "text/html"), .text)
        XCTAssertEqual(BodyFormat.kind(of: [0x89, 0x50, 0x4E, 0x47], contentType: "image/png"), .image)
        XCTAssertEqual(BodyFormat.kind(of: [0x00, 0x01, 0xFF], contentType: nil), .binary)
        XCTAssertEqual(BodyFormat.kind(of: Array("[1,2]".utf8), contentType: nil), .json)
        XCTAssertEqual(BodyFormat.kind(of: [], contentType: nil), .empty)
    }

    func testGzipFraming() {
        // gzip header with FNAME "a" then payload bytes 0xAA 0xBB
        let gz: [UInt8] = [0x1F, 0x8B, 8, 0x08, 0, 0, 0, 0, 0, 3, 0x61, 0x00, 0xAA, 0xBB]
        XCTAssertEqual(CompressionFraming.gzipPayload(gz).map(Array.init), [0xAA, 0xBB])
        XCTAssertNil(CompressionFraming.gzipPayload([0x00, 0x01]))
        XCTAssertEqual(Array(CompressionFraming.zlibPayload([0x78, 0x9C, 0x01, 0x02])), [0x01, 0x02])
        XCTAssertEqual(Array(CompressionFraming.zlibPayload([0xCB, 0x48])), [0xCB, 0x48])
    }

    func testFilter() {
        var a = CapturedExchange(kind: .https, method: "POST", scheme: "https", host: "api.example.com", port: 443, path: "/v1/login")
        a.statusCode = 401
        a.responseHeaders = HTTPHeaders([("Content-Type", "application/json")])
        var b = CapturedExchange(kind: .http, method: "GET", scheme: "http", host: "cdn.example.com", port: 80, path: "/img.png")
        b.statusCode = 200
        var c = CapturedExchange(kind: .tunnel, method: "CONNECT", scheme: "https", host: "other.net", port: 443, path: "")
        c.error = "timed out"
        let all = [a, b, c]
        XCTAssertEqual(TrafficFilter(searchText: "login").apply(all).map(\.id), [a.id])
        XCTAssertEqual(TrafficFilter(searchText: "status:4xx").apply(all).map(\.id), [a.id])
        XCTAssertEqual(TrafficFilter(searchText: "status:200").apply(all).map(\.id), [b.id])
        XCTAssertEqual(TrafficFilter(searchText: "type:json method:post").apply(all).map(\.id), [a.id])
        XCTAssertEqual(TrafficFilter(searchText: "-cdn example").apply(all).map(\.id), [a.id])
        XCTAssertEqual(TrafficFilter(statusClasses: [.failed]).apply(all).map(\.id), [c.id])
        XCTAssertEqual(TrafficFilter(kinds: [.tunnel, .http]).apply(all).map(\.id), [b.id, c.id])
        XCTAssertEqual(TrafficFilter(methods: ["GET"]).apply(all).map(\.id), [b.id])
        XCTAssertEqual(TrafficFilter(host: "API.example.com").apply(all).map(\.id), [a.id])
        XCTAssertEqual(c.url, "other.net:443")
        XCTAssertEqual(a.url, "https://api.example.com/v1/login")
    }

    func testCurl() {
        var e = CapturedExchange(kind: .https, method: "POST", scheme: "https", host: "api.example.com", port: 8443, path: "/x?y=1")
        e.requestHeaders = HTTPHeaders([("Host", "api.example.com"), ("Content-Type", "application/json"), ("X-Q", "it's")])
        let cmd = CurlExporter.command(for: e, body: Array(#"{"a":1}"#.utf8))
        XCTAssertTrue(cmd.contains("'https://api.example.com:8443/x?y=1'"))
        XCTAssertTrue(cmd.contains(#"-H 'X-Q: it'\''s'"#))
        XCTAssertTrue(cmd.contains(#"--data-raw '{"a":1}'"#))
        XCTAssertFalse(cmd.contains("Host:"))
    }
}
