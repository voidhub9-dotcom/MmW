import SwiftUI
import UIKit

struct CertificatesView: View {
    @EnvironmentObject private var controller: ProxyController
    @State private var summary: CertificateAuthority.Summary?
    @State private var trusted: Bool?
    @State private var checking = false
    @State private var certificateFile: URL?
    @State private var errorMessage: String?
    @State private var confirmGenerate = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    WarningBox(
                        title: "Only on devices you own",
                        message: "Trusting a root certificate lets whoever holds its private key read and alter TLS traffic on this device. RocketProxy generates the key on this iPhone, keeps it in the keychain (this device only) and uses it only for hosts you put on a profile's decryption allow-list. Apple, App Store, iCloud, billing and payment hosts are never decrypted. Remove the certificate when you are done testing."
                    )
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .listRowBackground(Color.clear)
                }

                Section("Status") {
                    if let summary {
                        statusRow
                        KeyValueRow("Name", summary.commonName)
                        KeyValueRow("Valid until", summary.notAfter.formatted(date: .abbreviated, time: .omitted))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SHA-256 fingerprint").font(.subheadline).foregroundStyle(Theme.secondaryText)
                            Text(summary.sha256Fingerprint)
                                .font(.system(.caption2, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    } else {
                        Label("No CA generated. HTTPS can only be relayed as encrypted tunnels.", systemImage: "seal")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }

                Section("Actions") {
                    Button {
                        if summary == nil { generate() } else { confirmGenerate = true }
                    } label: {
                        Label(summary == nil ? "Generate CA Certificate" : "Regenerate CA Certificate", systemImage: "key.fill")
                    }
                    if summary != nil {
                        Button {
                            openInstallPage()
                        } label: {
                            Label("Install in Settings (via Safari)", systemImage: "safari")
                        }
                        if let certificateFile {
                            ShareLink(item: certificateFile) {
                                Label("Share or Save Certificate File (.cer)", systemImage: "square.and.arrow.up")
                            }
                        }
                        Button {
                            Task { await checkTrust() }
                        } label: {
                            Label(checking ? "Checking…" : "Check Trust Again", systemImage: "arrow.clockwise")
                        }
                        .disabled(checking)
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Delete CA From This Device", systemImage: "trash")
                        }
                    }
                }

                Section {
                    NavigationLink {
                        CertificateGuideView()
                    } label: {
                        Label("Installation & Removal Guide", systemImage: "book")
                    }
                } footer: {
                    Text("Apps that pin certificates will reject RocketProxy's certificate. That is expected; RocketProxy does not bypass pinning and passes such hosts through automatically.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Certificate")
            .task { await reload() }
            .refreshable { await reload() }
            .confirmationDialog("Replace the current CA?", isPresented: $confirmGenerate, titleVisibility: .visible) {
                Button("Regenerate", role: .destructive) { generate() }
            } message: {
                Text("The installed profile for the old CA stops working. Remove it in Settings and install the new one.")
            }
            .confirmationDialog("Delete the CA private key and certificate?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { deleteCA() }
            } message: {
                Text("HTTPS decryption stops immediately. Also remove the installed profile: Settings › General › VPN & Device Management.")
            }
            .alert("Certificate", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @ViewBuilder private var statusRow: some View {
        switch trusted {
        case .some(true):
            Label("Installed and fully trusted", systemImage: "checkmark.seal.fill").foregroundStyle(Theme.success)
        case .some(false):
            VStack(alignment: .leading, spacing: 4) {
                Label("Not trusted yet", systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.warning)
                Text("Install the profile, then enable it under Settings › General › About › Certificate Trust Settings.")
                    .font(.caption).foregroundStyle(Theme.secondaryText)
            }
        case .none:
            Label("Checking trust…", systemImage: "hourglass").foregroundStyle(Theme.secondaryText)
        }
    }

    private func reload() async {
        let ca = controller.certificateAuthority
        summary = ca.summary()
        if let der = ca.certificateDER() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("RocketProxy-CA.cer")
            try? der.write(to: url, options: .atomic)
            certificateFile = url
        } else {
            certificateFile = nil
        }
        await checkTrust()
    }

    private func checkTrust() async {
        guard summary != nil else {
            trusted = nil
            return
        }
        checking = true
        let ca = controller.certificateAuthority
        let result = await Task.detached(priority: .userInitiated) { ca.isTrustedBySystem() }.value
        trusted = result
        checking = false
    }

    private func generate() {
        do {
            try controller.certificateAuthority.generate()
            Task {
                await controller.certificateAuthorityChanged()
                await reload()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deleteCA() {
        do {
            try controller.certificateAuthority.delete()
            Task {
                await controller.certificateAuthorityChanged()
                await reload()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func openInstallPage() {
        guard let url = controller.certificateDownloadURL else {
            errorMessage = "Start the proxy first (Proxy tab). Safari downloads the certificate from RocketProxy at http://127.0.0.1:\(controller.activeConfiguration.port)/ca.cer. Alternatively use \"Share or Save Certificate File\" and open the file from the Files app."
            return
        }
        UIApplication.shared.open(url)
    }
}

struct CertificateGuideView: View {
    var body: some View {
        List {
            Section("Install") {
                GuideStep(number: 1, text: "Certificate tab › Generate CA Certificate.")
                GuideStep(number: 2, text: "Start the proxy, then tap \"Install in Settings (via Safari)\". Safari asks to download a configuration profile: tap Allow. (Or share the .cer file to Files and open it there.)")
                GuideStep(number: 3, text: "Open Settings. Tap \"Profile Downloaded\" near the top (or Settings › General › VPN & Device Management), select RocketProxy CA, tap Install and enter your passcode.")
                GuideStep(number: 4, text: "Settings › General › About › Certificate Trust Settings: turn on full trust for the RocketProxy CA. Without this step iOS installs the certificate but does not trust it for TLS.")
                GuideStep(number: 5, text: "Back in RocketProxy, the Certificate tab should show \"Installed and fully trusted\". Add the hosts you want to inspect to the profile's decryption allow-list and enable HTTPS decryption.")
            }
            Section("Remove") {
                GuideStep(number: 1, text: "Settings › General › About › Certificate Trust Settings: turn off trust for the RocketProxy CA.")
                GuideStep(number: 2, text: "Settings › General › VPN & Device Management › RocketProxy CA › Remove Profile.")
                GuideStep(number: 3, text: "In RocketProxy: Certificate › Delete CA From This Device. This deletes the private key from the keychain.")
                GuideStep(number: 4, text: "Optional: Settings › General › VPN & Device Management › VPN › remove the RocketProxy configuration, or delete the app (this removes the VPN configuration and its data).")
            }
            Section("What gets decrypted") {
                Text("Only hosts matching the active profile's decryption allow-list, while HTTPS decryption is on, and only if the client accepts the certificate. Everything else is relayed as an encrypted tunnel; Apple, App Store, iCloud, billing and payment hosts are always relayed encrypted.")
                    .font(.footnote)
            }
            Section("When an app refuses the certificate") {
                Text("Apps with certificate pinning, and some system services, refuse certificates from user-installed CAs. RocketProxy records the failure, adds the host to Settings › Auto-bypassed hosts and relays it untouched from then on. It does not try to defeat pinning.")
                    .font(.footnote)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Certificate Guide")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GuideStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Theme.accent.opacity(0.2), in: Circle())
                .foregroundStyle(Theme.accent)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }
}
