import Foundation
import Network
import Security

/// Local HTTP/HTTPS debugging proxy on Network.framework.
///
/// * Plain HTTP (absolute-form requests): forwarded and recorded.
/// * CONNECT to hosts on the decryption allow-list (and not protected): TLS is terminated with a
///   leaf certificate from the local CA, requests are forwarded to the real server over a normally
///   validated TLS connection and recorded.
/// * Every other CONNECT: opaque byte relay; only host, port and byte counts are recorded.
///
/// Forwarded bytes are never modified apart from the standard proxy hop-by-hop handling
/// (request line rewritten to origin-form; Proxy-Connection/Proxy-Authorization dropped).
final class ProxyEngine: @unchecked Sendable {
    struct State {
        var configuration: ProxyConfiguration
        var autoBypassed: Set<String>
        var statistics = ProxyStatistics()
        var connections: [ObjectIdentifier: AsyncConnection] = [:]
    }

    let recorder: TrafficRecorder
    let certificateAuthority: CertificateAuthority?
    let queue = DispatchQueue(label: "rocketproxy.network")
    private let autoBypassStore: AutoBypassStore
    private let state: Locked<State>
    private var listener: NWListener?
    private var mitm: MITMManager!

    init(configuration: ProxyConfiguration, recorder: TrafficRecorder,
         certificateAuthority: CertificateAuthority?, autoBypassStore: AutoBypassStore) {
        self.recorder = recorder
        self.certificateAuthority = certificateAuthority
        self.autoBypassStore = autoBypassStore
        self.state = Locked(State(configuration: configuration, autoBypassed: autoBypassStore.load()))
        self.mitm = MITMManager(engine: self)
    }

    var configuration: ProxyConfiguration { state.current.configuration }

    var statistics: ProxyStatistics {
        var stats = state.current.statistics
        stats.recordedExchanges = recorder.count
        return stats
    }

    // MARK: - Lifecycle

    /// Binds the listener and returns the port it listens on.
    @discardableResult
    func start() async throws -> UInt16 {
        let config = configuration
        guard let port = NWEndpoint.Port(rawValue: config.port) else { throw ProxyNetworkError.invalidPort }
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        let parameters = NWParameters(tls: nil, tcp: tcp)
        parameters.allowLocalEndpointReuse = true
        let listener: NWListener
        if config.listenOnAllInterfaces {
            listener = try NWListener(using: parameters, on: port)
        } else {
            parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: port)
            listener = try NWListener(using: parameters)
        }
        listener.newConnectionHandler = { [weak self] connection in
            self?.accept(connection)
        }
        self.listener = listener

        let once = OnceFlag()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            listener.stateUpdateHandler = { [weak self] newState in
                switch newState {
                case .ready:
                    if once.claim() { continuation.resume() }
                case .failed(let error), .waiting(let error):
                    self?.state.withLock { $0.statistics.lastError = error.localizedDescription }
                    if once.claim() { continuation.resume(throwing: error) }
                    listener.cancel()
                case .cancelled:
                    if once.claim() { continuation.resume(throwing: ProxyNetworkError.cancelled) }
                default:
                    break
                }
            }
            listener.start(queue: queue)
        }
        state.withLock {
            $0.statistics.startedAt = Date()
            $0.statistics.listeningPort = config.port
            $0.statistics.lastError = nil
        }
        certificateAuthority?.purgeLeafCertificates()
        return config.port
    }

    func stop() {
        listener?.cancel()
        listener = nil
        mitm.stopAll()
        let open = state.withLock { s -> [AsyncConnection] in
            let list = Array(s.connections.values)
            s.connections.removeAll()
            s.statistics.activeConnections = 0
            s.statistics.listeningPort = nil
            return list
        }
        open.forEach { $0.cancel() }
        recorder.flush()
    }

    func updateConfiguration(_ configuration: ProxyConfiguration) {
        state.withLock {
            $0.configuration = configuration
            $0.autoBypassed = autoBypassStore.load()
        }
        certificateAuthority?.invalidateCache()
    }

    // MARK: - Bookkeeping

    func track(_ connection: AsyncConnection) {
        state.withLock {
            $0.connections[ObjectIdentifier(connection)] = connection
            $0.statistics.activeConnections = $0.connections.count
            $0.statistics.totalConnections += 1
        }
    }

    func untrack(_ connection: AsyncConnection) {
        state.withLock {
            $0.connections.removeValue(forKey: ObjectIdentifier(connection))
            $0.statistics.activeConnections = $0.connections.count
        }
    }

    func addTraffic(up: Int64, down: Int64) {
        state.withLock {
            $0.statistics.bytesOut += up
            $0.statistics.bytesIn += down
        }
    }

    func interceptionDecision(for host: String) -> InterceptionDecision {
        let snapshot = state.current
        return InterceptionPolicy.decide(
            host: host,
            configuration: snapshot.configuration,
            autoBypassed: snapshot.autoBypassed,
            certificateAuthorityReady: certificateAuthority?.isGenerated ?? false
        )
    }

    /// Called when a client aborts the TLS handshake with our certificate. The host is passed
    /// through from now on; RocketProxy never tries to defeat pinning.
    func markClientRejectedCertificate(host: String) {
        let hosts = state.withLock { s -> Set<String> in
            s.autoBypassed.insert(host.lowercased())
            return s.autoBypassed
        }
        autoBypassStore.save(hosts)
    }

    func record(_ exchange: CapturedExchange, requestBody: BodyCapture?, responseBody: BodyCapture?) {
        let config = configuration
        if exchange.kind == .tunnel, !config.recordTunnels { return }
        var e = exchange
        if let requestBody {
            let snap = requestBody.snapshot()
            e.requestBodySize = snap.total
            e.requestBodyTruncated = snap.truncated
        }
        if let responseBody {
            let snap = responseBody.snapshot()
            e.responseBodySize = snap.total
            e.responseBodyTruncated = snap.truncated
        }
        addTraffic(up: e.kind == .tunnel ? e.bytesUp : e.requestBodySize,
                   down: e.kind == .tunnel ? e.bytesDown : e.responseBodySize)
        recorder.record(
            e,
            requestBody: config.captureBodies ? requestBody?.snapshot().bytes : nil,
            responseBody: config.captureBodies ? responseBody?.snapshot().bytes : nil,
            redact: config.redactSensitiveData
        )
    }

    // MARK: - Accept

    private func accept(_ connection: NWConnection) {
        let client = AsyncConnection(connection, queue: queue)
        track(client)
        Task {
            defer {
                client.cancel()
                self.untrack(client)
            }
            do {
                try await client.start(timeout: 10)
            } catch {
                return
            }
            let session = ClientSession(engine: self, client: client)
            await session.runPlainProxy()
        }
    }

    /// Entry point for decrypted connections handed over by the MITM listener.
    func acceptDecrypted(_ connection: NWConnection, host: String, port: Int) {
        let client = AsyncConnection(connection, queue: queue)
        track(client)
        Task {
            defer {
                client.cancel()
                self.untrack(client)
            }
            do {
                try await client.start(timeout: 15)
            } catch {
                var failure = CapturedExchange(kind: .https, method: "TLS", scheme: "https", host: host, port: port, path: "/")
                failure.completedAt = Date()
                if case NWError.tls(let status) = error {
                    self.markClientRejectedCertificate(host: host)
                    failure.error = "Client rejected the RocketProxy certificate (TLS \(status))."
                    failure.note = "Either the RocketProxy CA is not installed and fully trusted, or the app pins its certificates. The host is now passed through untouched. Reset in Settings › Auto-bypassed hosts."
                } else {
                    failure.error = "TLS handshake with client failed: \(error.localizedDescription)"
                }
                self.record(failure, requestBody: nil, responseBody: nil)
                return
            }
            let session = ClientSession(engine: self, client: client)
            await session.runDecrypted(host: host, port: port)
        }
    }

    func intercept(client: AsyncConnection, initialBytes: [UInt8], host: String, port: Int) async throws {
        try await mitm.intercept(client: client, initialBytes: initialBytes, host: host, port: port)
    }
}

// MARK: - Upstream

struct UpstreamTarget: Equatable {
    var host: String
    var port: Int
    var tls: Bool
}

final class Upstream {
    let target: UpstreamTarget
    let connection: AsyncConnection
    let reader: StreamReader

    init(target: UpstreamTarget, connection: AsyncConnection) {
        self.target = target
        self.connection = connection
        self.reader = StreamReader(connection)
    }
}

/// One client connection's single reusable upstream connection.
final class UpstreamSlot {
    private let queue: DispatchQueue
    private(set) var current: Upstream?

    init(queue: DispatchQueue) {
        self.queue = queue
    }

    func connection(for target: UpstreamTarget) async throws -> Upstream {
        if let current, current.target == target { return current }
        close()
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.connectionTimeout = 20
        let parameters: NWParameters
        if target.tls {
            // Upstream TLS uses the system's default certificate validation; RocketProxy never
            // relaxes server certificate checks.
            let tls = NWProtocolTLS.Options()
            sec_protocol_options_add_tls_application_protocol(tls.securityProtocolOptions, "http/1.1")
            parameters = NWParameters(tls: tls, tcp: tcp)
        } else {
            parameters = NWParameters(tls: nil, tcp: tcp)
        }
        guard let port = NWEndpoint.Port(rawValue: UInt16(clamping: target.port)) else { throw ProxyNetworkError.invalidPort }
        let connection = AsyncConnection(NWConnection(host: NWEndpoint.Host(target.host), port: port, using: parameters), queue: queue)
        try await connection.start(timeout: 25)
        let upstream = Upstream(target: target, connection: connection)
        current = upstream
        return upstream
    }

    /// Hands the upstream over (protocol upgrade) without closing it.
    func detach() -> Upstream? {
        defer { current = nil }
        return current
    }

    func close() {
        current?.connection.cancel()
        current = nil
    }
}

// MARK: - Client session

final class ClientSession {
    private let engine: ProxyEngine
    private let client: AsyncConnection
    private let reader: StreamReader
    private let upstream: UpstreamSlot

    init(engine: ProxyEngine, client: AsyncConnection) {
        self.engine = engine
        self.client = client
        self.reader = StreamReader(client)
        self.upstream = UpstreamSlot(queue: engine.queue)
    }

    deinit {
        upstream.close()
    }

    /// Connection accepted on the proxy port.
    func runPlainProxy() async {
        while true {
            let request: HTTPRequestHead
            do {
                guard let head = try await reader.readHead() else { return }
                request = try HTTPHeadParser.parseRequest(head)
            } catch {
                await sendSimpleResponse(status: 400, reason: "Bad Request", body: "RocketProxy could not parse the request: \(error)")
                return
            }

            if request.method == "CONNECT" {
                await handleConnect(request)
                return
            }

            if request.target.hasPrefix("/") {
                // Direct (non-proxy) request to the proxy port: serve the local pages.
                await serveLocal(path: request.target)
                return
            }

            guard let target = AbsoluteTarget.parse(request.target) else {
                await sendSimpleResponse(status: 400, reason: "Bad Request", body: "Unsupported request target: \(request.target)")
                return
            }
            if isLocalPageRequest(target) {
                await serveLocal(path: target.path)
                return
            }
            if target.scheme != "http" {
                await sendSimpleResponse(status: 501, reason: "Not Implemented", body: "Use CONNECT for https URLs.")
                return
            }
            let keepAlive = await forward(request: request, scheme: "http", host: target.host, port: target.port,
                                          path: target.path, kind: .http, note: nil)
            if !keepAlive { return }
        }
    }

    /// Connection whose TLS was terminated by the MITM listener for `host:port`.
    func runDecrypted(host: String, port: Int) async {
        while true {
            let request: HTTPRequestHead
            do {
                guard let head = try await reader.readHead() else { return }
                request = try HTTPHeadParser.parseRequest(head)
            } catch {
                await sendSimpleResponse(status: 400, reason: "Bad Request", body: "RocketProxy could not parse the request: \(error)")
                return
            }
            var path = request.target
            if let absolute = AbsoluteTarget.parse(request.target) { path = absolute.path }
            guard path.hasPrefix("/") || request.method == "OPTIONS" else {
                await sendSimpleResponse(status: 400, reason: "Bad Request", body: "Unsupported request target.")
                return
            }
            let keepAlive = await forward(request: request, scheme: "https", host: host, port: port,
                                          path: path, kind: .https, note: nil)
            if !keepAlive { return }
        }
    }

    private func isLocalPageRequest(_ target: AbsoluteTarget) -> Bool {
        if target.host == BuiltInPolicy.localCertificateHost { return true }
        let loopback = ["127.0.0.1", "localhost", "::1"].contains(target.host)
        return loopback && target.port == Int(engine.configuration.port)
    }

    // MARK: CONNECT

    private func handleConnect(_ request: HTTPRequestHead) async {
        guard let hp = HostPort.parse(request.target, defaultPort: 443) else {
            await sendSimpleResponse(status: 400, reason: "Bad Request", body: "Invalid CONNECT target")
            return
        }
        var exchange = CapturedExchange(kind: .tunnel, method: "CONNECT", scheme: "https", host: hp.host, port: hp.port,
                                        path: "", httpVersion: request.version, requestHeaders: request.headers)
        let decision = engine.interceptionDecision(for: hp.host)

        if decision == .decrypt {
            do {
                try await client.send(Array("HTTP/1.1 200 Connection Established\r\n\r\n".utf8))
                guard let first = try await reader.peekByte() else { return }
                if first == 0x16 { // TLS handshake record
                    try await engine.intercept(client: client, initialBytes: reader.drain(), host: hp.host, port: hp.port)
                    return
                }
                exchange.note = "Not a TLS connection; relayed without decryption"
            } catch {
                exchange.error = "Interception failed: \(error.localizedDescription)"
                exchange.completedAt = Date()
                engine.record(exchange, requestBody: nil, responseBody: nil)
                return
            }
            await relayTunnel(exchange, host: hp.host, port: hp.port, alreadyAcknowledged: true)
            return
        }

        if case .passthrough(let reason) = decision { exchange.note = reason }
        await relayTunnel(exchange, host: hp.host, port: hp.port, alreadyAcknowledged: false)
    }

    private func relayTunnel(_ initial: CapturedExchange, host: String, port: Int, alreadyAcknowledged: Bool) async {
        var exchange = initial
        let slot = UpstreamSlot(queue: engine.queue)
        let remote: Upstream
        do {
            remote = try await slot.connection(for: UpstreamTarget(host: host, port: port, tls: false))
        } catch {
            exchange.error = "Could not connect to \(host):\(port): \(error.localizedDescription)"
            exchange.statusCode = alreadyAcknowledged ? nil : 502
            exchange.completedAt = Date()
            if !alreadyAcknowledged {
                await sendSimpleResponse(status: 502, reason: "Bad Gateway", body: exchange.error ?? "")
            }
            engine.record(exchange, requestBody: nil, responseBody: nil)
            return
        }
        do {
            if !alreadyAcknowledged {
                try await client.send(Array("HTTP/1.1 200 Connection Established\r\n\r\n".utf8))
            }
        } catch {
            slot.close()
            return
        }
        exchange.statusCode = 200
        exchange.statusText = "Connection Established"
        exchange.responseStartedAt = Date()
        let (up, down) = await Relay.pipe(client, initialToB: reader.drain(), remote.connection, initialToA: [])
        exchange.bytesUp = up
        exchange.bytesDown = down
        exchange.completedAt = Date()
        engine.record(exchange, requestBody: nil, responseBody: nil)
    }

    // MARK: Forwarding

    /// Forwards one request/response exchange. Returns true if the client connection can be reused.
    private func forward(request: HTTPRequestHead, scheme: String, host: String, port: Int,
                         path: String, kind: CapturedExchange.Kind, note: String?) async -> Bool {
        let config = engine.configuration
        var exchange = CapturedExchange(kind: kind, method: request.method, scheme: scheme, host: host, port: port,
                                        path: path, httpVersion: request.version, requestHeaders: request.headers)
        exchange.note = note
        let requestCapture = BodyCapture(limit: config.effectiveBodyLimit)
        let responseCapture = BodyCapture(limit: config.effectiveBodyLimit)
        let clientKeepAlive = HTTPHeadParser.isKeepAlive(version: request.version, headers: request.headers)

        let requestFraming: BodyFraming
        do {
            requestFraming = try HTTPHeadParser.requestFraming(request)
        } catch {
            exchange.error = "\(error)"
            exchange.statusCode = 400
            exchange.completedAt = Date()
            await sendSimpleResponse(status: 400, reason: "Bad Request", body: "\(error)")
            engine.record(exchange, requestBody: nil, responseBody: nil)
            return false
        }

        var outgoing = request.headers
        outgoing.remove(name: "Proxy-Connection")
        outgoing.remove(name: "Proxy-Authorization")
        if !outgoing.contains("Host") {
            let defaultPort = scheme == "https" ? 443 : 80
            outgoing.add(name: "Host", value: port == defaultPort ? host : "\(host):\(port)")
        }
        let outgoingHead = HTTPRequestHead(method: request.method, target: path, version: request.version, headers: outgoing)

        let server: Upstream
        do {
            server = try await upstream.connection(for: UpstreamTarget(host: host, port: port, tls: scheme == "https"))
        } catch {
            exchange.error = "Could not connect to \(host):\(port): \(error.localizedDescription)"
            exchange.statusCode = 502
            exchange.completedAt = Date()
            await sendSimpleResponse(status: 502, reason: "Bad Gateway", body: exchange.error ?? "")
            engine.record(exchange, requestBody: nil, responseBody: nil)
            return false
        }

        var responseHeadSent = false
        var uploadTask: Task<Date, Error>?
        do {
            try await server.connection.send(outgoingHead.serialized())
            let clientReader = reader
            uploadTask = Task {
                try await Relay.body(requestFraming, from: clientReader, to: server.connection, capture: requestCapture)
                return Date()
            }

            var response: HTTPResponseHead
            while true {
                guard let headBytes = try await server.reader.readHead() else { throw ProxyNetworkError.upstreamClosed }
                if exchange.responseStartedAt == nil { exchange.responseStartedAt = Date() }
                response = try HTTPHeadParser.parseResponse(headBytes)
                try await client.send(headBytes)
                responseHeadSent = true
                if (100..<200).contains(response.status), response.status != 101 { continue }
                break
            }
            exchange.statusCode = response.status
            exchange.statusText = response.reason
            exchange.responseHTTPVersion = response.version
            exchange.responseHeaders = response.headers

            if response.status == 101 {
                exchange.requestSentAt = try await uploadTask?.value
                exchange.completedAt = Date()
                exchange.note = "Protocol switched (\(response.headers["Upgrade"] ?? "upgrade")); subsequent frames are relayed but not recorded"
                engine.record(exchange, requestBody: requestCapture, responseBody: nil)
                if let upgraded = upstream.detach() {
                    _ = await Relay.pipe(client, initialToB: reader.drain(), upgraded.connection, initialToA: upgraded.reader.drain())
                }
                return false
            }

            let responseFraming = try HTTPHeadParser.responseFraming(response, requestMethod: request.method)
            try await Relay.body(responseFraming, from: server.reader, to: client, capture: responseCapture)
            exchange.requestSentAt = try await uploadTask?.value
            exchange.completedAt = Date()

            let serverKeepAlive = HTTPHeadParser.isKeepAlive(version: response.version, headers: response.headers)
                && responseFraming != .untilClose
            if !serverKeepAlive { upstream.close() }
            engine.record(exchange, requestBody: requestCapture, responseBody: responseCapture)
            return clientKeepAlive && responseFraming != .untilClose
        } catch {
            uploadTask?.cancel()
            upstream.close()
            exchange.error = (error as? LocalizedError)?.errorDescription ?? "\(error)"
            exchange.completedAt = Date()
            if !responseHeadSent {
                exchange.statusCode = 502
                await sendSimpleResponse(status: 502, reason: "Bad Gateway", body: "RocketProxy: \(exchange.error ?? "upstream error")")
            }
            engine.record(exchange, requestBody: requestCapture, responseBody: responseCapture)
            return false
        }
    }

    // MARK: Local responses

    private func sendSimpleResponse(status: Int, reason: String, body: String, contentType: String = "text/plain; charset=utf-8") async {
        await sendResponse(status: status, reason: reason, body: Array(body.utf8), headers: [("Content-Type", contentType)])
    }

    private func sendResponse(status: Int, reason: String, body: [UInt8], headers extra: [(String, String)]) async {
        var headers = HTTPHeaders(extra)
        headers.add(name: "Content-Length", value: String(body.count))
        headers.add(name: "Connection", value: "close")
        headers.add(name: "Cache-Control", value: "no-store")
        let head = HTTPResponseHead(version: "HTTP/1.1", status: status, reason: reason, headers: headers)
        try? await client.send(head.serialized + body)
    }

    private func serveLocal(path: String) async {
        let route = path.split(separator: "?").first.map(String.init) ?? path
        let der = engine.certificateAuthority?.certificateDER()
        switch route {
        case "/ca.cer", "/ssl", "/cert":
            guard let der else {
                await sendSimpleResponse(status: 404, reason: "Not Found", body: "No RocketProxy CA has been generated. Open RocketProxy › Certificates › Generate CA.")
                return
            }
            await sendResponse(status: 200, reason: "OK", body: Array(der), headers: [
                ("Content-Type", "application/x-x509-ca-cert"),
                ("Content-Disposition", "attachment; filename=\"RocketProxy-CA.cer\"")
            ])
        case "/ca.pem":
            guard let der else {
                await sendSimpleResponse(status: 404, reason: "Not Found", body: "No RocketProxy CA has been generated.")
                return
            }
            await sendResponse(status: 200, reason: "OK", body: Array(X509Builder.pem(Array(der)).utf8), headers: [
                ("Content-Type", "application/x-pem-file"),
                ("Content-Disposition", "attachment; filename=\"RocketProxy-CA.pem\"")
            ])
        case "/", "/index.html":
            let status = der == nil ? "No CA generated yet." : "CA available."
            let html = """
            <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
            <title>RocketProxy</title><style>body{font:17px -apple-system,sans-serif;background:#0b0d12;color:#e8eaf0;padding:24px;line-height:1.5}
            a{color:#ff7a45}code{background:#1a1e27;padding:2px 6px;border-radius:4px}.warn{border-left:3px solid #ffb020;padding-left:12px}</style></head>
            <body><h1>RocketProxy</h1><p>Local debugging proxy is running. \(status)</p>
            <p><a href="/ca.cer">Download the RocketProxy CA certificate</a></p>
            <p class="warn">Install it only on devices you own. Anyone holding a trusted CA's key can read TLS traffic
            on this device. The key never leaves this device. Remove it when you are done:
            Settings › General › VPN &amp; Device Management.</p>
            <p>After installing, enable it in <code>Settings › General › About › Certificate Trust Settings</code>.</p>
            </body></html>
            """
            await sendResponse(status: 200, reason: "OK", body: Array(html.utf8), headers: [("Content-Type", "text/html; charset=utf-8")])
        default:
            await sendSimpleResponse(status: 404, reason: "Not Found", body: "Not found")
        }
    }
}

// MARK: - TLS interception

/// Terminates TLS for allow-listed hosts. Network.framework cannot start TLS on an already
/// accepted TCP connection, so each intercepted host:port gets a loopback TLS listener that
/// presents that host's leaf certificate; the CONNECT tunnel is spliced into it.
final class MITMManager: @unchecked Sendable {
    private unowned let engine: ProxyEngine
    private let listeners = Locked<[String: (listener: NWListener, port: UInt16, lastUsed: Date)]>([:])
    static let maxListeners = 48

    init(engine: ProxyEngine) {
        self.engine = engine
    }

    func stopAll() {
        let all = listeners.withLock { dict -> [NWListener] in
            let values = dict.values.map(\.listener)
            dict.removeAll()
            return values
        }
        all.forEach { $0.cancel() }
    }

    func intercept(client: AsyncConnection, initialBytes: [UInt8], host: String, port: Int) async throws {
        let boundListenerPort = try await listenerPort(forHost: host, port: port)
        guard let loopbackPort = NWEndpoint.Port(rawValue: boundListenerPort) else { throw ProxyNetworkError.invalidPort }
        let loopback = AsyncConnection(NWConnection(host: "127.0.0.1", port: loopbackPort, using: .tcp), queue: engine.queue)
        try await loopback.start(timeout: 5)
        _ = await Relay.pipe(client, initialToB: initialBytes, loopback, initialToA: [])
    }

    private func listenerPort(forHost host: String, port: Int) async throws -> UInt16 {
        let key = "\(host):\(port)"
        if let existing = listeners.withLock({ dict -> UInt16? in
            guard var entry = dict[key] else { return nil }
            entry.lastUsed = Date()
            dict[key] = entry
            return entry.port
        }) {
            return existing
        }

        guard let ca = engine.certificateAuthority else { throw CertificateAuthorityError.notGenerated }
        let identity = try ca.identity(for: host)
        guard let secIdentity = sec_identity_create(identity) else { throw CertificateAuthorityError.identityNotFound(host) }

        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tls.securityProtocolOptions, secIdentity)
        sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv12)
        // Only HTTP/1.1 is parsed; clients that offer h2 and http/1.1 negotiate http/1.1.
        sec_protocol_options_add_tls_application_protocol(tls.securityProtocolOptions, "http/1.1")
        let parameters = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak engine] connection in
            engine?.acceptDecrypted(connection, host: host, port: port)
        }

        let once = OnceFlag()
        let boundPort: UInt16 = try await withCheckedThrowingContinuation { continuation in
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    if once.claim() {
                        if let p = listener.port?.rawValue {
                            continuation.resume(returning: p)
                        } else {
                            continuation.resume(throwing: ProxyNetworkError.invalidPort)
                        }
                    }
                case .failed(let error), .waiting(let error):
                    if once.claim() { continuation.resume(throwing: error) }
                    listener.cancel()
                case .cancelled:
                    if once.claim() { continuation.resume(throwing: ProxyNetworkError.cancelled) }
                default:
                    break
                }
            }
            listener.start(queue: engine.queue)
        }

        let evicted = listeners.withLock { dict -> [NWListener] in
            if let raced = dict[key] {
                // Another connection created one concurrently; keep the first.
                listener.cancel()
                _ = raced
                return []
            }
            dict[key] = (listener, boundPort, Date())
            guard dict.count > Self.maxListeners else { return [] }
            let oldest = dict.sorted { $0.value.lastUsed < $1.value.lastUsed }.prefix(dict.count - Self.maxListeners)
            oldest.forEach { dict.removeValue(forKey: $0.key) }
            return oldest.map(\.value.listener)
        }
        // Cancelling a listener does not affect connections it already accepted.
        evicted.forEach { $0.cancel() }
        return listeners.withLock { $0[key]?.port } ?? boundPort
    }
}
