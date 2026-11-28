import SwiftUI
import UIKit

struct TrafficDetailView: View {
    let exchange: CapturedExchange
    @EnvironmentObject private var traffic: TrafficStore
    @State private var section: Pane = .overview
    @State private var shareFile: ShareFile?
    @State private var copied: String?

    enum Pane: String, CaseIterable, Identifiable {
        case overview = "Overview"
        case request = "Request"
        case response = "Response"
        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Section", selection: $section) {
                ForEach(Pane.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            ScrollView {
                VStack(spacing: 14) {
                    switch section {
                    case .overview: overview
                    case .request: requestSection
                    case .response: responseSection
                    }
                }
                .padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(exchange.host)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { copy(exchange.url, label: "URL") } label: { Label("Copy URL", systemImage: "link") }
                    if exchange.kind != .tunnel {
                        Button {
                            copy(CurlExporter.command(for: exchange, body: traffic.body(exchange.requestBodyFile)), label: "cURL")
                        } label: { Label("Copy as cURL", systemImage: "terminal") }
                    }
                    Button {
                        if let url = try? traffic.exportHAR([exchange]) { shareFile = ShareFile(url: url) }
                    } label: { Label("Export as HAR", systemImage: "square.and.arrow.up") }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $shareFile) { ActivityView(items: [$0.url]) }
        .overlay(alignment: .bottom) {
            if let copied {
                Text("\(copied) copied")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.bottom, 20)
                    .transition(.opacity)
            }
        }
    }

    private func copy(_ text: String, label: String) {
        UIPasteboard.general.string = text
        withAnimation { copied = label }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { withAnimation { copied = nil } }
    }

    // MARK: Overview

    private var overview: some View {
        VStack(spacing: 14) {
            Card {
                Text(exchange.url)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                HStack(spacing: 8) {
                    MethodBadge(method: exchange.method)
                    if let code = exchange.statusCode {
                        Text("\(code) \(exchange.statusText ?? "")")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.statusColor(exchange))
                    }
                    Spacer()
                    Text(exchange.kind.label).font(.caption).foregroundStyle(Theme.secondaryText)
                }
            }
            if let error = exchange.error {
                WarningBox(title: "Error", message: error, color: Theme.danger, systemImage: "xmark.octagon.fill")
            }
            if let note = exchange.note {
                WarningBox(title: "Note", message: note, color: Theme.info, systemImage: "info.circle.fill")
            }
            if exchange.redacted {
                WarningBox(title: "Redacted", message: "Credentials, cookies and token-like fields were masked before this entry was saved.",
                           color: Theme.success, systemImage: "eye.slash.fill")
            }
            Card {
                Text("Details").font(.headline)
                KeyValueRow("Started", Theme.fullDateFormatter.string(from: exchange.startedAt))
                KeyValueRow("Duration", Theme.duration(exchange.durationMilliseconds))
                KeyValueRow("Host", "\(exchange.host):\(exchange.port)")
                KeyValueRow("Protocol", exchange.responseHTTPVersion ?? exchange.httpVersion)
                if exchange.kind == .tunnel {
                    KeyValueRow("Sent", BodyFormat.byteCount(exchange.bytesUp))
                    KeyValueRow("Received", BodyFormat.byteCount(exchange.bytesDown))
                } else {
                    KeyValueRow("Request body", BodyFormat.byteCount(exchange.requestBodySize))
                    KeyValueRow("Response body", BodyFormat.byteCount(exchange.responseBodySize))
                    KeyValueRow("Content type", exchange.mimeType ?? "—")
                }
            }
            if exchange.kind != .tunnel { timingCard }
        }
    }

    private var timingCard: some View {
        let start = exchange.startedAt
        let sent = exchange.requestSentAt ?? start
        let first = exchange.responseStartedAt ?? sent
        let end = exchange.completedAt ?? first
        let send = max(0, sent.timeIntervalSince(start) * 1000)
        let wait = max(0, first.timeIntervalSince(sent) * 1000)
        let receive = max(0, end.timeIntervalSince(first) * 1000)
        let total = max(send + wait + receive, 0.001)
        return Card {
            Text("Timing").font(.headline)
            GeometryReader { geo in
                HStack(spacing: 0) {
                    Rectangle().fill(Theme.info).frame(width: geo.size.width * send / total)
                    Rectangle().fill(Theme.warning).frame(width: geo.size.width * wait / total)
                    Rectangle().fill(Theme.success).frame(width: geo.size.width * receive / total)
                }
            }
            .frame(height: 8)
            .clipShape(Capsule())
            KeyValueRow("Request upload", Theme.duration(send))
            KeyValueRow("Waiting (TTFB)", Theme.duration(wait))
            KeyValueRow("Response download", Theme.duration(receive))
            Text("Upload is measured from when the request head arrived at RocketProxy and includes connecting to the server.")
                .font(.caption2).foregroundStyle(Theme.secondaryText)
        }
    }

    // MARK: Request / Response

    private var requestSection: some View {
        VStack(spacing: 14) {
            HeadersCard(title: "Request Headers", headers: exchange.requestHeaders) { copy($0, label: "Headers") }
            let query = exchange.queryItems
            if !query.isEmpty {
                Card {
                    Text("Query Parameters").font(.headline)
                    ForEach(Array(query.enumerated()), id: \.offset) { _, item in
                        KeyValueRow(item.name, item.value, monospaced: true)
                    }
                }
            }
            if exchange.kind != .tunnel {
                BodyCard(title: "Request Body", bytes: traffic.body(exchange.requestBodyFile),
                         contentType: exchange.requestMimeType, totalSize: exchange.requestBodySize,
                         truncated: exchange.requestBodyTruncated, stillEncoded: false)
            }
        }
    }

    @ViewBuilder private var responseSection: some View {
        if exchange.kind == .tunnel {
            WarningBox(title: "Encrypted tunnel",
                       message: "This connection was relayed without decryption, so only the host, port, timing and byte counts are known. Add the host to the profile's decryption allow-list and trust the RocketProxy CA to inspect it (protected Apple, billing and payment hosts are never decrypted).",
                       color: .purple, systemImage: "lock.fill")
        } else if let headers = exchange.responseHeaders {
            VStack(spacing: 14) {
                HeadersCard(title: "Response Headers", headers: headers) { copy($0, label: "Headers") }
                BodyCard(title: "Response Body", bytes: traffic.body(exchange.responseBodyFile),
                         contentType: exchange.mimeType, totalSize: exchange.responseBodySize,
                         truncated: exchange.responseBodyTruncated,
                         stillEncoded: !exchange.responseBodyDecoded && headers["Content-Encoding"] != nil)
            }
        } else {
            ContentUnavailableView("No response", systemImage: "arrow.down.circle.dotted",
                                   description: Text(exchange.error ?? "The server did not respond."))
        }
    }
}

struct KeyValueRow: View {
    let key: String
    let value: String
    var monospaced = false

    init(_ key: String, _ value: String, monospaced: Bool = false) {
        self.key = key
        self.value = value
        self.monospaced = monospaced
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(key).font(.subheadline).foregroundStyle(Theme.secondaryText)
            Spacer(minLength: 12)
            Text(value)
                .font(monospaced ? .system(.footnote, design: .monospaced) : .subheadline)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }
}

struct HeadersCard: View {
    let title: String
    let headers: HTTPHeaders
    let onCopy: (String) -> Void

    var body: some View {
        Card {
            HStack {
                Text(title).font(.headline)
                Text("\(headers.count)").font(.caption).foregroundStyle(Theme.secondaryText)
                Spacer()
                Button {
                    onCopy(headers.map { "\($0.name): \($0.value)" }.joined(separator: "\n"))
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
            }
            if headers.isEmpty {
                Text("None").font(.footnote).foregroundStyle(Theme.secondaryText)
            }
            ForEach(Array(headers.fields.enumerated()), id: \.offset) { _, field in
                VStack(alignment: .leading, spacing: 2) {
                    Text(field.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                    Text(field.value)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct BodyCard: View {
    let title: String
    let bytes: [UInt8]?
    let contentType: String?
    let totalSize: Int64
    let truncated: Bool
    let stillEncoded: Bool

    enum Mode: String, CaseIterable, Identifiable {
        case pretty = "Pretty"
        case raw = "Raw"
        case hex = "Hex"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .pretty
    static let displayLimit = 256 * 1024

    var body: some View {
        Card {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text(BodyFormat.byteCount(totalSize)).font(.caption).foregroundStyle(Theme.secondaryText)
            }
            if let bytes, !bytes.isEmpty {
                let kind = BodyFormat.kind(of: bytes, contentType: contentType)
                if truncated {
                    Text("Only the first \(BodyFormat.byteCount(Int64(bytes.count))) were captured (profile capture limit).")
                        .font(.caption).foregroundStyle(Theme.warning)
                }
                if stillEncoded {
                    Text("The body is still compressed: RocketProxy could not decode this Content-Encoding.")
                        .font(.caption).foregroundStyle(Theme.warning)
                }
                if kind == .image, let image = UIImage(data: Data(bytes)) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 320)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Text("\(Int(image.size.width))×\(Int(image.size.height))").font(.caption).foregroundStyle(Theme.secondaryText)
                } else {
                    Picker("Format", selection: $mode) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    ScrollView(.horizontal) {
                        Text(rendered(bytes, kind: kind))
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if bytes.count > Self.displayLimit {
                        Text("Showing the first \(BodyFormat.byteCount(Int64(Self.displayLimit))). Export as HAR for the full captured body.")
                            .font(.caption2).foregroundStyle(Theme.secondaryText)
                    }
                    Button {
                        UIPasteboard.general.string = String(decoding: bytes, as: UTF8.self)
                    } label: {
                        Label("Copy Body", systemImage: "doc.on.doc")
                    }
                    .font(.footnote)
                    .disabled(kind == .binary)
                }
            } else if totalSize > 0 {
                Text("Body not stored (body capture is off, or it could not be inspected for secrets).")
                    .font(.footnote).foregroundStyle(Theme.secondaryText)
            } else {
                Text("No body").font(.footnote).foregroundStyle(Theme.secondaryText)
            }
        }
    }

    private func rendered(_ bytes: [UInt8], kind: BodyKind) -> String {
        let slice = Array(bytes.prefix(Self.displayLimit))
        switch mode {
        case .hex:
            return BodyFormat.hexDump(slice)
        case .raw:
            return kind == .binary ? BodyFormat.hexDump(slice) : String(decoding: slice, as: UTF8.self)
        case .pretty:
            if kind == .json, bytes.count <= Self.displayLimit, let pretty = BodyFormat.prettyJSON(bytes) {
                return pretty
            }
            return kind == .binary ? BodyFormat.hexDump(slice) : String(decoding: slice, as: UTF8.self)
        }
    }
}
