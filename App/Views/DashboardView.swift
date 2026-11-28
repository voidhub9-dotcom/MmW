import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var controller: ProxyController
    @EnvironmentObject private var traffic: TrafficStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PowerButton(status: controller.status) {
                        Task { await controller.toggle() }
                    }
                    .padding(.top, 8)

                    Text(statusLine)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)

                    if case .failed(let message) = controller.status {
                        WarningBox(title: "Proxy could not start", message: message, color: Theme.danger,
                                   systemImage: "xmark.octagon.fill")
                    }
                    if let error = controller.lastError {
                        WarningBox(title: "Problem", message: error, color: Theme.danger, systemImage: "xmark.octagon.fill")
                    }
                    if controller.needsRestartForPort {
                        WarningBox(title: "Restart required",
                                   message: "The active profile's port changed. Stop and start the proxy to listen on the new port.")
                    }

                    configurationCard
                    statisticsCard
                    if controller.mode == .inApp { inAppInstructions }
                    privacyNote
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("RocketProxy")
        }
    }

    private var statusLine: String {
        switch controller.status {
        case .running:
            let port = controller.runningPort ?? controller.activeConfiguration.port
            return controller.mode == .tunnel
                ? "System HTTP/HTTPS proxy → 127.0.0.1:\(port)"
                : "Listening on \(controller.activeConfiguration.listenOnAllInterfaces ? "all interfaces" : "127.0.0.1"):\(port)"
        case .starting: return "Starting the local proxy…"
        case .stopping: return "Stopping…"
        case .stopped: return "Tap to start capturing HTTP traffic on this device."
        case .failed: return "Fix the problem below and try again."
        }
    }

    private var configurationCard: some View {
        Card {
            Text("Configuration").font(.headline)
            if ProxyController.tunnelModeAvailable {
                Picker("Mode", selection: $controller.mode) {
                    ForEach(ProxyController.Mode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(controller.status.isActive)
            } else {
                Label("In-app mode (Lite build without Network Extension)", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            Divider().overlay(Theme.cardBorder)
            HStack {
                Text("Profile")
                Spacer()
                Menu {
                    ForEach(controller.configurationSet.configurations) { config in
                        Button {
                            Task { await controller.select(config.id) }
                        } label: {
                            if config.id == controller.configurationSet.activeID {
                                Label(config.name, systemImage: "checkmark")
                            } else {
                                Text(config.name)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(controller.activeConfiguration.name)
                        Image(systemName: "chevron.up.chevron.down").font(.caption)
                    }
                }
            }
            row("Port", "\(controller.activeConfiguration.port)")
            row("HTTPS decryption", controller.activeConfiguration.decryptHTTPS
                ? "\(controller.activeConfiguration.decryptHosts.count) allowed host pattern(s)" : "Off")
            row("Redaction", controller.activeConfiguration.redactSensitiveData ? "On" : "Off")
            row("Body capture", controller.activeConfiguration.captureBodies
                ? BodyFormat.byteCount(Int64(controller.activeConfiguration.effectiveBodyLimit)) + " max" : "Off")
        }
    }

    private var statisticsCard: some View {
        let counts = traffic.counts
        return Card {
            Text("Session").font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(title: "Captured", value: "\(counts.total)", color: Theme.accent)
                StatTile(title: "Decrypted HTTPS", value: "\(counts.decrypted)", color: Theme.success)
                StatTile(title: "Tunnels", value: "\(counts.tunnels)", color: .purple)
                StatTile(title: "Errors", value: "\(counts.errors)", color: Theme.danger)
                StatTile(title: "Open connections", value: "\(controller.statistics.activeConnections)", color: Theme.info)
                StatTile(title: "Data",
                         value: BodyFormat.byteCount(controller.statistics.bytesIn + controller.statistics.bytesOut),
                         color: Theme.warning)
            }
        }
    }

    private var inAppInstructions: some View {
        Card {
            Label("Using in-app mode", systemImage: "iphone.radiowaves.left.and.right").font(.headline)
            Text("""
            iOS suspends RocketProxy shortly after you switch to another app, so in-app mode is for:
            • another device on the same Wi-Fi: enable "Listen on all interfaces" in the profile and set that device's HTTP proxy to this iPhone's IP and port \(controller.activeConfiguration.port);
            • the iOS Simulator: set your Mac's HTTP and HTTPS proxy to 127.0.0.1:\(controller.activeConfiguration.port);
            • testing in a split-screen or picture-in-picture session.
            For device-wide capture while you use other apps, use System (VPN profile) mode.
            """)
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
        }
    }

    private var privacyNote: some View {
        Label("Captured traffic stays on this device. RocketProxy has no server, analytics or telemetry.",
              systemImage: "lock.shield")
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(Theme.secondaryText).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

struct PowerButton: View {
    let status: ProxyController.Status
    let action: () -> Void

    private var color: Color {
        switch status {
        case .running: return Theme.success
        case .starting, .stopping: return Theme.warning
        case .failed: return Theme.danger
        case .stopped: return Theme.secondaryText
        }
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 170, height: 170)
                Circle()
                    .stroke(color.opacity(0.6), lineWidth: 3)
                    .frame(width: 150, height: 150)
                VStack(spacing: 6) {
                    if status == .starting || status == .stopping {
                        ProgressView().controlSize(.large)
                    } else {
                        Image(systemName: "power").font(.system(size: 44, weight: .semibold))
                    }
                    Text(status.label).font(.headline)
                }
                .foregroundStyle(color)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(status.isActive ? "Stop proxy" : "Start proxy")
        .sensoryFeedback(.impact, trigger: status)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.title3.weight(.semibold).monospacedDigit()).foregroundStyle(color)
            Text(title).font(.caption).foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 12))
    }
}
