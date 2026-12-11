// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import UIKit

enum TLITheme {
    static let brand = Color(hex: 0x445EDE)
    static let background = Color(hex: 0xF5F6F7)
    static let card = Color.white
    static let rowSeparator = Color(hex: 0xE8E8E8)
    static let text = Color(hex: 0x262626)
    static let secondaryText = Color(hex: 0x757575)
    static let placeholderText = Color(hex: 0xC3C3C3)
    static let danger = Color(hex: 0xFF3B30)
    static let success = Color(hex: 0x15803D)
    static let warning = Color(hex: 0xFFD180)
    static let warningBackground = Color(hex: 0xFFF3E0)
    static let softBackground = Color(hex: 0xF2F2F7)
    static let iconOrange = Color(hex: 0xEE7840)

    static let rowHeight: CGFloat = 50
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    init(tliHex: String) {
        let cleaned = tliHex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let value = UInt32(cleaned, radix: 16) ?? 0x445EDE
        self.init(hex: value)
    }
}

extension UIColor {
    convenience init(tliHex: String) {
        let cleaned = tliHex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let value = UInt32(cleaned, radix: 16) ?? 0x445EDE
        self.init(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}

struct TLIPrimaryButtonStyle: ButtonStyle {
    var filled = true
    var height: CGFloat = 48

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(filled ? Color.white : TLITheme.brand)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(filled ? TLITheme.brand : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(filled ? Color.clear : TLITheme.brand, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct TLISecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(TLITheme.text)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(RoundedRectangle(cornerRadius: 6).fill(TLITheme.softBackground))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct TLICard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .background(TLITheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(TLITheme.rowSeparator.opacity(0.6), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
    }
}

struct TLISectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
            }
        }
        .textCase(nil)
    }
}

struct TLIRowChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(TLITheme.placeholderText)
    }
}

struct TLIEmptyStateView: View {
    let icon: String
    let title: String
    var detail: String?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(TLITheme.placeholderText)
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(TLITheme.text)
                .multilineTextAlignment(.center)
            if let detail {
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(TLITheme.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

struct TLIBadge: View {
    let text: String
    var color: Color = TLITheme.brand

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

enum TLIDateFormat {
    static func formatter(_ style: DateTLIStyle) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = style.formatPattern
        return formatter
    }

    static func string(_ date: Date, style: DateTLIStyle) -> String {
        formatter(style).string(from: date)
    }

    static func short(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

enum TLIMoney {
    static func currencySymbol(_ code: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.currencySymbol ?? code
    }

    static func string(_ amount: Decimal, code: String) -> String {
        let symbol = currencySymbol(code)
        return "\(symbol)\(amount.tliFormattedAmount)"
    }

    static func plain(_ amount: Decimal) -> String {
        amount.tliFormattedAmount
    }
}

enum TLIAppEnvironment {
    static var serviceHost: String { "47.237.145.124" }
    static var ratesBaseURL: URL { URL(string: "http://\(serviceHost):9097")! }
    static var aiBaseURL: URL { URL(string: "http://\(serviceHost):8110")! }
    static var ossTokenURL: URL { URL(string: "http://\(serviceHost):8097/aliyun/security/token")! }
    static var supportBaseURL: URL { URL(string: "http://\(serviceHost):8090")! }
    static var supportEmail: String {
        (Bundle.main.object(forInfoDictionaryKey: "SUPPORT_EMAIL") as? String) ?? "support@dailymaster.net"
    }
    static var aiBid: String {
        (Bundle.main.object(forInfoDictionaryKey: "AI_BID") as? String) ?? "6844866257"
    }
    static var ossCheckKey: String {
        (Bundle.main.object(forInfoDictionaryKey: "OSS_STS_CHECK_KEY") as? String) ?? ""
    }
}
