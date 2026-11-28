import SwiftUI
import UIKit

enum Theme {
    static let accent = Color(red: 1.0, green: 0.478, blue: 0.271)
    static let background = Color(red: 0.043, green: 0.051, blue: 0.071)
    static let card = Color(red: 0.086, green: 0.098, blue: 0.129)
    static let cardBorder = Color.white.opacity(0.06)
    static let secondaryText = Color.white.opacity(0.6)
    static let success = Color(red: 0.25, green: 0.85, blue: 0.55)
    static let warning = Color(red: 1.0, green: 0.69, blue: 0.13)
    static let danger = Color(red: 1.0, green: 0.36, blue: 0.36)
    static let info = Color(red: 0.36, green: 0.62, blue: 1.0)

    static func statusColor(_ exchange: CapturedExchange) -> Color {
        switch exchange.statusClass {
        case .success: return success
        case .redirect: return info
        case .clientError: return warning
        case .serverError, .failed: return danger
        case .informational: return secondaryText
        case nil: return secondaryText
        }
    }

    static func methodColor(_ method: String) -> Color {
        switch method.uppercased() {
        case "GET": return info
        case "POST": return success
        case "PUT", "PATCH": return warning
        case "DELETE": return danger
        case "CONNECT": return Color.purple
        default: return secondaryText
        }
    }

    static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    static let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    static func duration(_ ms: Double?) -> String {
        guard let ms else { return "—" }
        if ms < 1000 { return String(format: "%.0f ms", ms) }
        return String(format: "%.2f s", ms / 1000)
    }
}

struct Card<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardBorder))
    }
}

struct WarningBox: View {
    let title: String
    let message: String
    var color: Color = Theme.warning
    var systemImage = "exclamationmark.triangle.fill"

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage).foregroundStyle(color).font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(message).font(.footnote).foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(color.opacity(0.35)))
    }
}

struct MethodBadge: View {
    let method: String

    var body: some View {
        Text(method.uppercased())
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .foregroundStyle(Theme.methodColor(method))
            .background(Theme.methodColor(method).opacity(0.15), in: RoundedRectangle(cornerRadius: 5))
    }
}

/// UIActivityViewController for files (HAR, certificate).
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL
}
