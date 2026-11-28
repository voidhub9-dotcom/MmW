import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var controller: ProxyController
    @EnvironmentObject private var traffic: TrafficStore
    @State private var editing: ProxyConfiguration?
    @State private var shareFile: ShareFile?
    @State private var confirmClear = false
    @State private var confirmRemoveVPN = false
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(controller.configurationSet.configurations) { config in
                        HStack {
                            Button {
                                Task { await controller.select(config.id) }
                            } label: {
                                HStack {
                                    Image(systemName: config.id == controller.configurationSet.activeID ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(Theme.accent)
                                    VStack(alignment: .leading) {
                                        Text(config.name).foregroundStyle(.primary)
                                        Text("Port \(config.port) · " + (config.decryptHTTPS ? "Decrypting \(config.decryptHosts.count) pattern(s)" : "No decryption"))
                                            .font(.caption).foregroundStyle(Theme.secondaryText)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            Button {
                                editing = config
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                            }
                            .buttonStyle(.borderless)
                        }
                        .swipeActions {
                            if controller.configurationSet.configurations.count > 1 {
                                Button(role: .destructive) {
                                    Task { await controller.delete(config.id) }
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                            Button {
                                Task { await controller.duplicate(config) }
                            } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                        }
                    }
                    Button {
                        editing = ProxyConfiguration(name: "Profile \(controller.configurationSet.configurations.count + 1)")
                    } label: {
                        Label("New Profile", systemImage: "plus")
                    }
                } header: {
                    Text("Profiles")
                } footer: {
                    Text("Tap a profile to make it active. Changes apply to a running proxy immediately, except the port.")
                }

                Section("Data") {
                    Button {
                        do {
                            shareFile = ShareFile(url: try traffic.exportHAR(traffic.exchanges))
                        } catch {
                            exportError = error.localizedDescription
                        }
                    } label: {
                        Label("Export All Traffic as HAR", systemImage: "square.and.arrow.up")
                    }
                    .disabled(traffic.exchanges.isEmpty)
                    Button(role: .destructive) {
                        confirmClear = true
                    } label: {
                        Label("Delete All Captured Traffic", systemImage: "trash")
                    }
                    NavigationLink {
                        AutoBypassView()
                    } label: {
                        HStack {
                            Label("Auto-bypassed Hosts", systemImage: "arrow.uturn.right.circle")
                            Spacer()
                            Text("\(controller.autoBypassedHosts.count)").foregroundStyle(Theme.secondaryText)
                        }
                    }
                }

                #if !ROCKETPROXY_LITE
                Section {
                    Button(role: .destructive) {
                        confirmRemoveVPN = true
                    } label: {
                        Label("Remove VPN Configuration", systemImage: "network.slash")
                    }
                } header: {
                    Text("System")
                } footer: {
                    Text("RocketProxy installs a VPN configuration only to host the on-device proxy. It routes no packets to any server.")
                }
                #endif

                Section("Privacy") {
                    Label("All processing happens on this device. No accounts, servers, analytics or crash reporting.", systemImage: "lock.shield")
                    Label("Redaction masks credentials, cookies and token-like fields before anything is saved (on by default).", systemImage: "eye.slash")
                    Label("Traffic is stored in the app's private container until you delete it or the app.", systemImage: "internaldrive")
                }
                .font(.footnote)

                Section("About") {
                    KeyValueRow("Version", SharedEnvironment.appVersion)
                    KeyValueRow("Build", ProxyController.tunnelModeAvailable ? "Full (Network Extension)" : "Lite (in-app only)")
                    KeyValueRow("Storage", SharedEnvironment.isUsingAppGroup ? "Shared App Group" : "App container")
                    KeyValueRow("License", "MIT, free and open source")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .sheet(item: $editing) { config in
                NavigationStack {
                    ProfileEditorView(configuration: config)
                }
            }
            .sheet(item: $shareFile) { ActivityView(items: [$0.url]) }
            .confirmationDialog("Delete all captured traffic from this device?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete All", role: .destructive) {
                    Task {
                        await controller.clearTraffic()
                        traffic.resetAfterClear()
                    }
                }
            }
            #if !ROCKETPROXY_LITE
            .confirmationDialog("Remove RocketProxy's VPN configuration?", isPresented: $confirmRemoveVPN, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    Task { await controller.removeVPNConfiguration() }
                }
            }
            #endif
            .alert("Export failed", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(exportError ?? "")
            }
        }
    }
}

struct AutoBypassView: View {
    @EnvironmentObject private var controller: ProxyController

    var body: some View {
        List {
            Section {
                if controller.autoBypassedHosts.isEmpty {
                    Text("None").foregroundStyle(Theme.secondaryText)
                }
                ForEach(controller.autoBypassedHosts, id: \.self) { host in
                    Text(host).font(.system(.body, design: .monospaced))
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await controller.removeAutoBypass(host) }
                            } label: { Label("Remove", systemImage: "trash") }
                        }
                }
            } footer: {
                Text("Clients for these hosts rejected RocketProxy's certificate (CA not trusted, or certificate pinning). They are relayed encrypted. Remove a host to try decrypting it again, e.g. after trusting the CA.")
            }
            if !controller.autoBypassedHosts.isEmpty {
                Button("Clear All", role: .destructive) {
                    Task { await controller.clearAutoBypass() }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Auto-bypassed Hosts")
        .task { await controller.refreshStatistics() }
    }
}

struct ProfileEditorView: View {
    @EnvironmentObject private var controller: ProxyController
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ProxyConfiguration
    @State private var portText: String

    static let bodyLimits: [Int] = [64 * 1024, 256 * 1024, 1024 * 1024, 4 * 1024 * 1024, 16 * 1024 * 1024]

    init(configuration: ProxyConfiguration) {
        _draft = State(initialValue: configuration)
        _portText = State(initialValue: String(configuration.port))
    }

    private var errors: [String] {
        var list = draft.validationErrors
        if UInt16(portText) == nil { list.append("Port must be a number between 1024 and 65535.") }
        return list
    }

    var body: some View {
        Form {
            Section("General") {
                TextField("Name", text: $draft.name)
                HStack {
                    Text("Port")
                    TextField("9090", text: $portText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: portText) { _, value in
                            if let port = UInt16(value) { draft.port = port }
                        }
                }
                Toggle("Listen on all interfaces (in-app mode)", isOn: $draft.listenOnAllInterfaces)
                if draft.listenOnAllInterfaces {
                    Text("Other devices on this network can use RocketProxy and their traffic is recorded here. Use only on networks you trust. System (VPN profile) mode always listens on 127.0.0.1 only.")
                        .font(.caption).foregroundStyle(Theme.warning)
                }
            }

            Section {
                Toggle("Decrypt HTTPS", isOn: $draft.decryptHTTPS)
                NavigationLink {
                    HostListEditor(
                        title: "Decrypt These Hosts",
                        footer: "Only hosts you own or are authorised to test. Patterns: api.example.com (exact), *.example.com (domain and subdomains), * (all non-protected hosts). Apple, App Store, iCloud, billing and payment hosts are never decrypted.",
                        hosts: $draft.decryptHosts
                    )
                } label: {
                    HStack {
                        Text("Decryption allow-list")
                        Spacer()
                        Text("\(draft.decryptHosts.count)").foregroundStyle(Theme.secondaryText)
                    }
                }
            } header: {
                Text("HTTPS")
            } footer: {
                Text("Requires the RocketProxy CA to be installed and fully trusted. Hosts not on the list are relayed encrypted.")
            }

            Section {
                NavigationLink {
                    HostListEditor(
                        title: "Bypass Proxy",
                        footer: "iOS sends requests to these hosts directly, without RocketProxy (System mode). Supports *.example.com.",
                        hosts: $draft.bypassHosts
                    )
                } label: {
                    HStack {
                        Text("Bypass list")
                        Spacer()
                        Text("\(draft.bypassHosts.count)").foregroundStyle(Theme.secondaryText)
                    }
                }
            } header: {
                Text("Routing")
            }

            Section {
                Toggle("Capture bodies", isOn: $draft.captureBodies)
                Picker("Max body per message", selection: $draft.maxCapturedBodyBytes) {
                    ForEach(Self.bodyLimits, id: \.self) { limit in
                        Text(BodyFormat.byteCount(Int64(limit))).tag(limit)
                    }
                }
                .disabled(!draft.captureBodies)
                Toggle("Redact sensitive data", isOn: $draft.redactSensitiveData)
                Toggle("Record encrypted tunnels", isOn: $draft.recordTunnels)
            } header: {
                Text("Capture")
            } footer: {
                Text(draft.redactSensitiveData
                     ? "Authorization, cookies, API keys and password/token fields in JSON, forms and query strings are masked before saving."
                     : "Redaction is off: credentials and tokens are stored in plain text on this device. Turn it back on unless you need the raw values.")
            }

            if !errors.isEmpty {
                Section {
                    ForEach(errors, id: \.self) { Text($0).foregroundStyle(Theme.danger).font(.footnote) }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(draft.name.isEmpty ? "Profile" : draft.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task {
                        await controller.save(draft)
                        dismiss()
                    }
                }
                .disabled(!errors.isEmpty)
            }
        }
        .onAppear {
            if !Self.bodyLimits.contains(draft.maxCapturedBodyBytes) {
                draft.maxCapturedBodyBytes = 1024 * 1024
            }
        }
    }
}

struct HostListEditor: View {
    let title: String
    let footer: String
    @Binding var hosts: [String]
    @State private var newHost = ""

    private var newHostValid: Bool {
        let pattern = HostPattern(newHost)
        return pattern.isValid && !hosts.map { HostPattern($0) }.contains(pattern)
    }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("api.example.com or *.example.com", text: $newHost)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .onSubmit(add)
                    Button("Add", action: add).disabled(!newHostValid)
                }
            }
            Section {
                if hosts.isEmpty {
                    Text("Empty").foregroundStyle(Theme.secondaryText)
                }
                ForEach(hosts, id: \.self) { host in
                    HStack {
                        Text(host).font(.system(.body, design: .monospaced))
                        if BuiltInPolicy.neverDecrypt.contains(host.replacingOccurrences(of: "*.", with: "")) {
                            Spacer()
                            Text("protected").font(.caption).foregroundStyle(Theme.warning)
                        }
                    }
                }
                .onDelete { hosts.remove(atOffsets: $0) }
            } footer: {
                Text(footer)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }

    private func add() {
        guard newHostValid else { return }
        hosts.append(HostPattern(newHost).raw)
        newHost = ""
    }
}
