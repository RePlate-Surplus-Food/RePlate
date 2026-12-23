import SwiftUI

// MARK: - Color System
// Palette: Cream backgrounds, Olive (#516020) accent, Mauve (#9C5A72) sparingly.
extension Color {
    // Primary olive accent
    static let rOlive       = Color(hex: "#516020")
    static let rMauve       = Color(hex: "#9C5A72")

    // Backward-compat aliases (keep so existing views still compile)
    static let rPrimaryStart = Color.rOlive
    static let rPrimaryEnd   = Color.rOlive
    static let rAccent       = Color.rMauve

    // Named asset colors (cream-aware light/dark via asset catalog)
    static let rBackground   = Color("Background")   // cream light / warm dark
    static let rCard         = Color("Card")          // off-white light / warm dark card
    static let rSurface      = Color("Surface")       // slightly deeper cream tint

    // Semantic text
    static let rTextPrimary   = Color(.label)
    static let rTextSecondary = Color(.secondaryLabel)
    static let rDivider       = Color(.separator)

    // Status
    static let rError   = Color(hex: "#FF3B30")
    static let rWarning = Color(hex: "#FF9500")
    static let rSuccess = Color(hex: "#34C759")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Gradient (kept for compile-compat but are now flat olive — no visible gradient)
extension LinearGradient {
    static let rPrimary = LinearGradient(
        colors: [.rOlive, .rOlive],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let rPrimaryVertical = LinearGradient(
        colors: [.rOlive, .rOlive],
        startPoint: .top,
        endPoint: .bottom
    )
    static let rAccentGradient = LinearGradient(
        colors: [Color.rMauve, Color.rMauve],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Typography
struct RFont {
    static let largeTitle  = Font.system(size: 34, weight: .bold,     design: .rounded)
    static let title1      = Font.system(size: 28, weight: .bold,     design: .rounded)
    static let title2      = Font.system(size: 22, weight: .bold,     design: .rounded)
    static let title3      = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let headline    = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let body        = Font.system(size: 17, weight: .regular,  design: .rounded)
    static let callout     = Font.system(size: 16, weight: .regular,  design: .rounded)
    static let subheadline = Font.system(size: 15, weight: .regular,  design: .rounded)
    static let footnote    = Font.system(size: 13, weight: .regular,  design: .rounded)
    static let caption1    = Font.system(size: 12, weight: .regular,  design: .rounded)
    static let caption2    = Font.system(size: 11, weight: .regular,  design: .rounded)
}

// MARK: - Spacing
struct RSpace {
    static let xxs: CGFloat = 4
    static let xs:  CGFloat = 8
    static let sm:  CGFloat = 12
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 24
    static let xl:  CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner Radius
struct RRadius {
    static let sm:  CGFloat = 12
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 20
    static let xl:  CGFloat = 28
    static let full: CGFloat = 999
}

// MARK: - Shadow helpers
extension View {
    func rShadow(opacity: Double = 0.07, radius: CGFloat = 10, y: CGFloat = 3) -> some View {
        self.shadow(color: Color.black.opacity(opacity), radius: radius, x: 0, y: y)
    }
    func rCardShadow() -> some View {
        self.shadow(color: Color.rOlive.opacity(0.10), radius: 14, x: 0, y: 5)
    }
}

// MARK: - Glass Modifier (cream-aware)
struct GlassCard: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: RRadius.lg)
                    .fill(colorScheme == .dark
                          ? Color.white.opacity(0.06)
                          : Color.white.opacity(0.55))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: RRadius.lg))
            )
            .overlay(
                RoundedRectangle(cornerRadius: RRadius.lg)
                    .stroke(Color.rOlive.opacity(colorScheme == .dark ? 0.15 : 0.12), lineWidth: 1)
            )
    }
}

extension View {
    func glassCard() -> some View { modifier(GlassCard()) }
}

// MARK: - Haptics
struct Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
