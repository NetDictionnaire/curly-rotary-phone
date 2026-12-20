import SwiftUI

enum AppTheme {
    static let background = Color(hex: "#0B0B0F")
    static let surface = Color(hex: "#15151C")
    static let surfaceElevated = Color(hex: "#1F1F29")
    static let border = Color(hex: "#2C2C3A")
    static let accent = Color(hex: "#30D158")
    static let accentSecondary = Color(hex: "#4F8CFF")
    static let warning = Color(hex: "#FF9F0A")
    static let danger = Color(hex: "#FF453A")
    static let textPrimary = Color(hex: "#F5F5F7")
    static let textSecondary = Color(hex: "#9898A6")

    static func muscleColor(for muscle: MuscleGroup) -> Color {
        Color(hex: muscle.colorHex)
    }

    static func setTypeColor(for setType: SetType) -> Color {
        switch setType {
        case .warmup: return warning
        case .working: return accentSecondary
        case .dropSet: return Color(hex: "#BF5AF2")
        case .failure: return danger
        }
    }
}

extension Color {
    init(hex: String) {
        let sanitized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)

        let r, g, b, a: Double
        switch sanitized.count {
        case 3:
            r = Double((value >> 8) & 0xF) / 15.0
            g = Double((value >> 4) & 0xF) / 15.0
            b = Double(value & 0xF) / 15.0
            a = 1.0
        case 6:
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
            a = 1.0
        case 8:
            r = Double((value >> 24) & 0xFF) / 255.0
            g = Double((value >> 16) & 0xFF) / 255.0
            b = Double((value >> 8) & 0xFF) / 255.0
            a = Double(value & 0xFF) / 255.0
        default:
            r = 0.08
            g = 0.08
            b = 0.11
            a = 1.0
        }

        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

struct IronCardModifier: ViewModifier {
    var elevated: Bool = false
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(elevated ? AppTheme.surfaceElevated : AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
    }
}

struct IronPillModifier: ViewModifier {
    var background: Color = AppTheme.surfaceElevated
    var foreground: Color = AppTheme.textPrimary
    var border: Color = AppTheme.border

    func body(content: Content) -> some View {
        content
            .font(.caption.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(background))
            .overlay(Capsule().strokeBorder(border, lineWidth: 1))
    }
}

extension View {
    func ironCard(elevated: Bool = false, cornerRadius: CGFloat = 16, padding: CGFloat = 14) -> some View {
        modifier(IronCardModifier(elevated: elevated, cornerRadius: cornerRadius, padding: padding))
    }

    func ironPill(
        background: Color = AppTheme.surfaceElevated,
        foreground: Color = AppTheme.textPrimary,
        border: Color = AppTheme.border
    ) -> some View {
        modifier(IronPillModifier(background: background, foreground: foreground, border: border))
    }
}
