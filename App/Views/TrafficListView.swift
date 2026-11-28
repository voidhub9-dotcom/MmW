import SwiftUI

struct TrafficListView: View {
    @EnvironmentObject private var traffic: TrafficStore
    @EnvironmentObject private var controller: ProxyController
    @State private var confirmClear = false
    @State private var shareFile: ShareFile?
    @State private var exportError: String?

    static let methods = ["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS", "CONNECT"]

    var body: some View {
        NavigationStack {
            let items = traffic.filtered
            List(items) { exchange in
                NavigationLink(value: exchange.id) {
                    TrafficRow(exchange: exchange)
                }
                .listRowBackground(Theme.background)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .overlay {
                if items.isEmpty {
                    if traffic.exchanges.isEmpty {
                        ContentUnavailableView("No traffic yet",
                                               systemImage: "antenna.radiowaves.left.and.right",
                                               description: Text("Start the proxy, then use the app or website you are testing."))
                    } else {
                        ContentUnavailableView.search(text: traffic.filter.searchText)
                    }
                }
            }
            .navigationTitle("Traffic")
            .navigationDestination(for: UUID.self) { id in
                if let exchange = traffic.exchange(id: id) {
                    TrafficDetailView(exchange: exchange)
                } else {
                    ContentUnavailableView("Entry no longer available", systemImage: "trash")
                }
            }
            .searchable(text: $traffic.filter.searchText, prompt: "Search: host: method: status: type:")
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { filterMenu }
                ToolbarItem(placement: .topBarTrailing) { actionsMenu }
            }
            .confirmationDialog("Delete all captured traffic from this device?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete All", role: .destructive) {
                    Task {
                        await controller.clearTraffic()
                        traffic.resetAfterClear()
                    }
                }
            }
            .sheet(item: $shareFile) { file in
                ActivityView(items: [file.url])
            }
            .alert("Export failed", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(exportError ?? "")
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            Section("Method") {
                ForEach(Self.methods, id: \.self) { method in
                    Toggle(method, isOn: setBinding(\.methods, method))
                }
            }
            Section("Status") {
                ForEach(StatusClass.allCases) { cls in
                    Toggle(cls.rawValue, isOn: setBinding(\.statusClasses, cls))
                }
            }
            Section("Kind") {
                ForEach(CapturedExchange.Kind.allCases) { kind in
                    Toggle(kind.label, isOn: setBinding(\.kinds, kind))
                }
            }
            Section("Host") {
                Picker("Host", selection: $traffic.filter.host) {
                    Text("All hosts").tag(String?.none)
                    ForEach(traffic.hosts, id: \.self) { host in
                        Text(host).tag(String?.some(host))
                    }
                }
            }
            if traffic.filter.isActive {
                Button("Reset Filters", role: .destructive) {
                    traffic.filter = TrafficFilter()
                }
            }
        } label: {
            let count = traffic.filter.activeFilterCount
            Label(count > 0 ? "Filters (\(count))" : "Filters",
                  systemImage: count > 0 ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
    }

    private var actionsMenu: some View {
        Menu {
            Button {
                export(traffic.filtered)
            } label: {
                Label(traffic.filter.isActive ? "Export Filtered as HAR" : "Export All as HAR", systemImage: "square.and.arrow.up")
            }
            .disabled(traffic.filtered.isEmpty)
            Button {
                traffic.isPaused.toggle()
            } label: {
                Label(traffic.isPaused ? "Resume Live Updates" : "Pause Live Updates",
                      systemImage: traffic.isPaused ? "play.fill" : "pause.fill")
            }
            Button(role: .destructive) {
                confirmClear = true
            } label: {
                Label("Delete All Traffic", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }

    private func export(_ entries: [CapturedExchange]) {
        do {
            shareFile = ShareFile(url: try traffic.exportHAR(entries))
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func setBinding<T: Hashable>(_ keyPath: WritableKeyPath<TrafficFilter, Set<T>>, _ value: T) -> Binding<Bool> {
        Binding(
            get: { traffic.filter[keyPath: keyPath].contains(value) },
            set: { on in
                if on {
                    traffic.filter[keyPath: keyPath].insert(value)
                } else {
                    traffic.filter[keyPath: keyPath].remove(value)
                }
            }
        )
    }
}

struct TrafficRow: View {
    let exchange: CapturedExchange

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                MethodBadge(method: exchange.method)
                if let code = exchange.statusCode {
                    Text("\(code)")
                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                        .foregroundStyle(Theme.statusColor(exchange))
                } else if exchange.error != nil {
                    Image(systemName: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(Theme.danger)
                }
                kindIcon
                Text(exchange.host)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(Theme.timeFormatter.string(from: exchange.startedAt))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
            }
            Text(exchange.kind == .tunnel ? (exchange.note ?? "Encrypted tunnel") : exchange.path)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(2)
            HStack(spacing: 12) {
                Label(Theme.duration(exchange.durationMilliseconds), systemImage: "clock")
                if exchange.kind == .tunnel {
                    Label(BodyFormat.byteCount(exchange.bytesUp + exchange.bytesDown), systemImage: "arrow.up.arrow.down")
                } else {
                    Label(BodyFormat.byteCount(exchange.responseBodySize), systemImage: "arrow.down")
                }
                if let mime = exchange.mimeType { Text(mime).lineLimit(1) }
            }
            .font(.caption2)
            .foregroundStyle(Theme.secondaryText.opacity(0.8))
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder private var kindIcon: some View {
        switch exchange.kind {
        case .https: Image(systemName: "lock.open.fill").font(.caption2).foregroundStyle(Theme.success)
        case .tunnel: Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.purple)
        case .http: EmptyView()
        }
    }
}
