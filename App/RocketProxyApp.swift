import SwiftUI

@main
struct RocketProxyApp: App {
    @StateObject private var controller = ProxyController()
    @StateObject private var traffic = TrafficStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(controller)
                .environmentObject(traffic)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .task {
                    traffic.start()
                    await controller.prepare()
                }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: controller.sceneDidEnterBackground()
            case .active:
                controller.sceneDidBecomeActive()
                traffic.refresh()
            default: break
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var traffic: TrafficStore

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Proxy", systemImage: "bolt.horizontal.circle.fill") }
            TrafficListView()
                .tabItem { Label("Traffic", systemImage: "list.bullet.rectangle.portrait") }
                .badge(traffic.exchanges.count > 0 ? min(traffic.exchanges.count, 999) : 0)
            CertificatesView()
                .tabItem { Label("Certificate", systemImage: "checkmark.seal") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
