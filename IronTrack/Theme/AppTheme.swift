import SwiftUI

enum AppTheme {
    // Deep Obsidian Athletic Palette
    static let background = Color(hex: "#06070A")
    static let surface = Color(hex: "#10121A")
    static let surfaceElevated = Color(hex: "#171A24")
    static let border = Color(hex: "#262B3A")
    static let accent = Color(hex: "#32F57A")
    static let accentMint = Color(hex: "#00D49E")
    static let accentSecondary = Color(hex: "#4FA3FF")
    static let accentPurple = Color(hex: "#C06EFF")
    static let warning = Color(hex: "#FFAB1A")
    static let danger = Color(hex: "#FF4D4F")
    static let textPrimary = Color(hex: "#F6F8FC")
    static let textSecondary = Color(hex: "#959CB2")

    // Signature Gradients
    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#3EFB82"), Color(hex: "#00D4A8")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var heroCardGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#171C28"), Color(hex: "#0E1118")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var specularBorder: LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.18), Color.white.opacity(0.05), border.opacity(0.55)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func accentBorderGradient(for color: Color) -> LinearGradient {
        LinearGradient(
            colors: [color.opacity(0.75), color.opacity(0.28), Color.white.opacity(0.08)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func muscleColor(for muscle: MuscleGroup) -> Color {
        Color(hex: muscle.colorHex)
    }

    static func setTypeColor(for setType: SetType) -> Color {
        switch setType {
        case .warmup: return warning
        case .working: return accentSecondary
        case .dropSet: return accentPurple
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

/// Atmospheric deep obsidian backdrop with subtle athletic neon energy orbs (iOS 17 safe).
struct IronAmbientBackground: View {
    var primaryGlow: Color = AppTheme.accent
    var secondaryGlow: Color = AppTheme.accentSecondary

    var body: some View {
        ZStack {
            AppTheme.background

            RadialGradient(
                colors: [primaryGlow.opacity(0.14), Color.clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 340
            )

            RadialGradient(
                colors: [secondaryGlow.opacity(0.09), Color.clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 300
            )

            RadialGradient(
                colors: [AppTheme.accentPurple.opacity(0.06), Color.clear],
                center: .bottom,
                startRadius: 30,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}

struct IronPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct IronCardModifier: ViewModifier {
    var elevated: Bool = false
    var cornerRadius: CGFloat = 18
    var padding: CGFloat = 14
    var glowColor: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let fillGradient = LinearGradient(
            colors: elevated
                ? [Color(hex: "#1C202E").opacity(0.96), Color(hex: "#12151E").opacity(0.96)]
                : [Color(hex: "#141722").opacity(0.92), Color(hex: "#0D0F16").opacity(0.94)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        content
            .padding(padding)
            .background {
                ZStack {
                    shape.fill(fillGradient)
                    if let glowColor {
                        shape.fill(
                            RadialGradient(
                                colors: [glowColor.opacity(0.16), Color.clear],
                                center: .topTrailing,
                                startRadius: 4,
                                endRadius: 190
                            )
                        )
                    }
                }
            }
            .overlay {
                if let glowColor {
                    shape.strokeBorder(AppTheme.accentBorderGradient(for: glowColor), lineWidth: 1.1)
                } else {
                    shape.strokeBorder(AppTheme.specularBorder, lineWidth: 0.9)
                }
            }
            .shadow(
                color: (glowColor ?? Color.black).opacity(glowColor != nil ? 0.18 : (elevated ? 0.48 : 0.30)),
                radius: elevated ? 16 : 10,
                x: 0,
                y: elevated ? 8 : 5
            )
    }
}

struct IronPillModifier: ViewModifier {
    var background: Color = AppTheme.surfaceElevated
    var foreground: Color = AppTheme.textPrimary
    var border: Color = AppTheme.border

    func body(content: Content) -> some View {
        content
            .font(.caption.weight(.bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(background.opacity(0.92))
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), border.opacity(0.75)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.9
                    )
            )
    }
}

extension View {
    func ironCard(
        elevated: Bool = false,
        cornerRadius: CGFloat = 18,
        padding: CGFloat = 14,
        glowColor: Color? = nil
    ) -> some View {
        modifier(
            IronCardModifier(
                elevated: elevated,
                cornerRadius: cornerRadius,
                padding: padding,
                glowColor: glowColor
            )
        )
    }

    func ironPill(
        background: Color = AppTheme.surfaceElevated,
        foreground: Color = AppTheme.textPrimary,
        border: Color = AppTheme.border
    ) -> some View {
        modifier(IronPillModifier(background: background, foreground: foreground, border: border))
    }
}
