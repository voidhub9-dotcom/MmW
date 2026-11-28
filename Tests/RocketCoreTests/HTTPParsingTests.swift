import XCTest
@testable import RocketCore

final class HTTPParsingTests: XCTestCase {
    func testHeadEndCRLFAndLF() {
        let crlf = Array("GET / HTTP/1.1\r\nHost: a\r\n\r\nBODY".utf8)
        XCTAssertEqual(HTTPHeadParser.headEnd(in: crlf), crlf.count - 4)
        let lf = Array("GET / HTTP/1.1\nHost: a\n\nBODY".utf8)
        XCTAssertEqual(HTTPHeadParser.headEnd(in: lf), lf.count - 4)
        XCTAssertNil(HTTPHeadParser.headEnd(in: Array("GET / HTTP/1.1\r\nHost: a\r\n".utf8)))
    }

    func testParseProxyRequest() throws {
        let raw = Array("POST http://api.example.com:8080/v1/items?x=1 HTTP/1.1\r\nHost: api.example.com:8080\r\nContent-Length: 5\r\nProxy-Connection: keep-alive\r\nX-Folded: a\r\n  b\r\n\r\n".utf8)
        let head = try HTTPHeadParser.parseRequest(raw)
        XCTAssertEqual(head.method, "POST")
        XCTAssertEqual(head.version, "HTTP/1.1")
        XCTAssertEqual(head.headers["content-length"], "5")
        XCTAssertEqual(head.headers["X-Folded"], "a b")
        XCTAssertEqual(try HTTPHeadParser.requestFraming(head), .contentLength(5))
        let target = try XCTUnwrap(AbsoluteTarget.parse(head.target))
        XCTAssertEqual(target, AbsoluteTarget(scheme: "http", host: "api.example.com", port: 8080, path: "/v1/items?x=1"))
    }

    func testAbsoluteTargetVariants() {
        XCTAssertEqual(AbsoluteTarget.parse("http://Example.COM")?.path, "/")
        XCTAssertEqual(AbsoluteTarget.parse("http://example.com?q=1")?.path, "/?q=1")
        XCTAssertEqual(AbsoluteTarget.parse("http://user:pw@example.com/a#frag")?.host, "example.com")
        XCTAssertEqual(AbsoluteTarget.parse("http://user:pw@example.com/a#frag")?.path, "/a")
        XCTAssertEqual(AbsoluteTarget.parse("http://[::1]:8080/x")?.host, "::1")
        XCTAssertEqual(AbsoluteTarget.parse("http://[::1]:8080/x")?.port, 8080)
        XCTAssertNil(AbsoluteTarget.parse("ftp://example.com/"))
        XCTAssertNil(AbsoluteTarget.parse("http://exa mple.com/"))
        XCTAssertNil(AbsoluteTarget.parse("http://example.com:99999/"))
    }

    func testConnectAuthority() {
        XCTAssertEqual(HostPort.parse("example.com:443", defaultPort: 443), HostPort(host: "example.com", port: 443))
        XCTAssertEqual(HostPort.parse("example.com", defaultPort: 443), HostPort(host: "example.com", port: 443))
        XCTAssertNil(HostPort.parse("example.com:0", defaultPort: 443))
        XCTAssertNil(HostPort.parse("", defaultPort: 443))
    }

    func testMalformed() {
        XCTAssertThrowsError(try HTTPHeadParser.parseRequest(Array("GARBAGE\r\n\r\n".utf8)))
        XCTAssertThrowsError(try HTTPHeadParser.parseRequest(Array("GET / HTTP/2.0\r\n\r\n".utf8)))
        XCTAssertThrowsError(try HTTPHeadParser.parseRequest(Array("GET / HTTP/1.1\r\nBad Header: x\r\n\r\n".utf8)))
        XCTAssertThrowsError(try HTTPHeadParser.parseResponse(Array("HTTP/1.1 abc OK\r\n\r\n".utf8)))
        let conflicting = try! HTTPHeadParser.parseRequest(Array("POST / HTTP/1.1\r\nContent-Length: 5\r\nContent-Length: 6\r\n\r\n".utf8))
        XCTAssertThrowsError(try HTTPHeadParser.requestFraming(conflicting))
        let negative = try! HTTPHeadParser.parseRequest(Array("POST / HTTP/1.1\r\nContent-Length: -1\r\n\r\n".utf8))
        XCTAssertThrowsError(try HTTPHeadParser.requestFraming(negative))
    }

    func testResponseFraming() throws {
        func resp(_ s: String) throws -> HTTPResponseHead { try HTTPHeadParser.parseResponse(Array(s.utf8)) }
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\n"), requestMethod: "GET"), .contentLength(10))
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\n"), requestMethod: "HEAD"), .none)
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.1 204 No Content\r\n\r\n"), requestMethod: "GET"), .none)
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.1 304 Not Modified\r\nContent-Length: 10\r\n\r\n"), requestMethod: "GET"), .none)
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.1 200 OK\r\nTransfer-Encoding: gzip, chunked\r\n\r\n"), requestMethod: "GET"), .chunked)
        XCTAssertEqual(try HTTPHeadParser.responseFraming(resp("HTTP/1.0 200 OK\r\n\r\n"), requestMethod: "GET"), .untilClose)
        let r = try resp("HTTP/1.1 404\r\n\r\n")
        XCTAssertEqual(r.status, 404)
        XCTAssertEqual(r.reason, "")
    }

    func testKeepAlive() {
        XCTAssertTrue(HTTPHeadParser.isKeepAlive(version: "HTTP/1.1", headers: HTTPHeaders()))
        XCTAssertFalse(HTTPHeadParser.isKeepAlive(version: "HTTP/1.1", headers: HTTPHeaders([("Connection", "close")])))
        XCTAssertFalse(HTTPHeadParser.isKeepAlive(version: "HTTP/1.0", headers: HTTPHeaders()))
        XCTAssertTrue(HTTPHeadParser.isKeepAlive(version: "HTTP/1.0", headers: HTTPHeaders([("Proxy-Connection", "Keep-Alive")])))
    }

    func testChunkedDecoderIncremental() throws {
        let body = Array("4\r\nWiki\r\n5;ext=1\r\npedia\r\nE\r\n in\r\n\r\nchunks.\r\n0\r\nX-Trailer: 1\r\n\r\nNEXT".utf8)
        // Feed one byte at a time to exercise every state boundary.
        var decoder = ChunkedDecoder()
        var payload: [UInt8] = []
        var consumedTotal = 0
        for byte in body {
            let (consumed, out) = try decoder.feed([byte])
            consumedTotal += consumed
            payload += out
            if decoder.isComplete { break }
        }
        XCTAssertTrue(decoder.isComplete)
        XCTAssertEqual(String(decoding: payload, as: UTF8.self), "Wikipedia in\r\n\r\nchunks.")
        XCTAssertEqual(consumedTotal, body.count - 4)

        // Whole buffer at once: remainder must be left unconsumed.
        var d2 = ChunkedDecoder()
        let (consumed, out) = try d2.feed(body)
        XCTAssertTrue(d2.isComplete)
        XCTAssertEqual(consumed, body.count - 4)
        XCTAssertEqual(out, payload)
    }

    func testChunkedDecoderRejectsGarbage() {
        var d = ChunkedDecoder()
        XCTAssertThrowsError(try d.feed(Array("zz\r\n".utf8)))
        var d2 = ChunkedDecoder()
        XCTAssertThrowsError(try d2.feed(Array("2\r\nabX\r\n".utf8)))
        var d3 = ChunkedDecoder()
        XCTAssertThrowsError(try d3.feed(Array(repeating: UInt8(ascii: "1"), count: 20) + [0x0D, 0x0A]))
    }

    func testBodyCapture() {
        let c = BodyCapture(limit: 5)
        c.append(Array("abc".utf8))
        c.append(Array("defgh".utf8))
        let s = c.snapshot()
        XCTAssertEqual(String(decoding: s.bytes, as: UTF8.self), "abcde")
        XCTAssertEqual(s.total, 8)
        XCTAssertTrue(s.truncated)
    }

    func testSerializeRequestHead() throws {
        let head = try HTTPHeadParser.parseRequest(Array("GET http://a.com/x HTTP/1.1\r\nHost: a.com\r\n\r\n".utf8))
        XCTAssertEqual(String(decoding: head.serialized(target: "/x"), as: UTF8.self), "GET /x HTTP/1.1\r\nHost: a.com\r\n\r\n")
    }
}
