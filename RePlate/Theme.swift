//
//  Theme.swift
//  RePlate
//
//  Created by Jyotika Sadani on 5/26/26.
//

import SwiftUI
import UIKit

struct Theme {
    
    // MARK: - Colors
    // Palette from the Lovable design: ink 151515, olive 656839, sand CBC9AD, sage CBD0B9, mint BDDBD0.
    struct Colors {
        private static func dynamic(_ light: String, _ dark: String) -> Color {
            Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
        }

        // Olive stays dark enough in dark mode for white text on it, and light enough to read on near-black.
        static let primary      = dynamic("656839", "7f8348")
        static let primaryGradientStart = primary
        static let primaryGradientEnd   = primary
        static let primaryDark  = Color(hex: "4a4c2a")
        static let primaryLight = dynamic("656839", "acaf98")
        /// The olive slab behind a pickup code.
        static let band         = Color(hex: "656839")

        static let mint         = Color(hex: "bddbd0")
        static let onMint       = Color(hex: "151515")
        static let sand         = dynamic("cbc9ad", "2e2f24")
        static let accent       = mint
        static let accentMauve  = dynamic("484a32", "cbd0b9")   // muted olive, for names and notes
        static let accentDark   = Color(hex: "484a32")

        static let pageBackground = dynamic("e6e8da", "151515")
        static let creamCard      = dynamic("f7f8f1", "21221a")

        // Surface Colors
        static let background          = pageBackground
        static let secondaryBackground = creamCard
        static let tertiaryBackground  = sand
        static let cardBackground      = creamCard
        static let elevatedCard        = creamCard
        static let floatingCard        = creamCard

        // Text Hierarchy
        static let label            = dynamic("151515", "eceee2")
        static let secondaryLabel   = dynamic("484a32", "acaf98")
        static let tertiaryLabel    = secondaryLabel.opacity(0.7)
        static let placeholderLabel = secondaryLabel.opacity(0.7)

        // Semantic Colors
        static let success      = primary
        static let successLight = mint.opacity(0.5)
        static let warning      = Color(hex: "a8741a")
        static let warningLight = Color(hex: "a8741a").opacity(0.15)
        static let error        = dynamic("962018", "ff786a")
        static let errorLight   = error.opacity(0.12)
        static let info         = primary
        static let infoLight    = primary.opacity(0.12)

        // Impact Colors (for environmental metrics)
        static let impactGreen = primary
        static let impactGold  = Color(hex: "a8741a")
        static let impactBlue  = primaryLight

        // Overlay & Glass
        static let overlay = Color.black.opacity(0.4)
        static let glassOverlay = Color.white.opacity(0.1)
        static let darkGlass = Color.black.opacity(0.05)

        // Dividers & Borders
        static let divider = dynamic("cbd0b9", "383a2b")
        static let border = divider
        static let focusBorder = primary
    }

    // MARK: - Display type
    /// Lovable sets titles in Outfit. Uses it when the font is bundled, the system font until then.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name = weight == .regular ? "Outfit-Regular" : "Outfit-SemiBold"
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size, relativeTo: size > 24 ? .largeTitle : .headline)
        }
        return .system(size: size, weight: weight)
    }

    // MARK: - Typography - Premium Hierarchy
    struct Typography {
        // Display Styles (Hero Sections)
        static let display = Font.system(size: 48, weight: .bold)
        static let displayHeavy = Font.system(size: 48, weight: .heavy)
        
        // Large Titles (Page Headers)
        static let largeTitle = Font.system(size: 34, weight: .bold)
        static let largeTitleHeavy = Font.system(size: 34, weight: .heavy)
        
        // Titles (Section Headers)
        static let title1 = Font.system(size: 28, weight: .bold)
        static let title2 = Font.system(size: 24, weight: .bold)
        static let title3 = Font.system(size: 20, weight: .semibold)
        
        // Headlines & Body
        static let headline = Font.system(size: 17, weight: .semibold)
        static let headlineMedium = Font.system(size: 17, weight: .medium)
        static let body = Font.system(size: 17, weight: .regular, design: .default)
        static let bodyMedium = Font.system(size: 17, weight: .medium, design: .default)
        static let bodySemibold = Font.system(size: 17, weight: .semibold, design: .default)
        
        // Supporting Text
        static let callout = Font.system(size: 16, weight: .regular, design: .default)
        static let calloutMedium = Font.system(size: 16, weight: .medium, design: .default)
        static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        static let subheadlineMedium = Font.system(size: 15, weight: .medium, design: .default)
        
        // Small Text
        static let footnote = Font.system(size: 13, weight: .regular, design: .default)
        static let footnoteMedium = Font.system(size: 13, weight: .medium, design: .default)
        static let caption = Font.system(size: 12, weight: .regular, design: .default)
        static let captionMedium = Font.system(size: 12, weight: .medium, design: .default)
        static let captionSemibold = Font.system(size: 12, weight: .semibold, design: .default)
        static let caption2 = Font.system(size: 11, weight: .regular, design: .default)
        
        // Special Purpose
        static let button = Font.system(size: 17, weight: .semibold)
        static let buttonLarge = Font.system(size: 18, weight: .semibold)
        static let navigationTitle = Font.system(size: 17, weight: .semibold, design: .default)
        static let tag = Font.system(size: 11, weight: .bold)
        static let monospaced = Font.system(size: 17, weight: .medium, design: .monospaced)
    }
    
    // MARK: - Spacing - Refined Scale
    struct Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let base: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 40
        static let huge: CGFloat = 48
        static let massive: CGFloat = 64
        
        // Semantic Spacing
        static let cardPadding: CGFloat = 20
        static let screenPadding: CGFloat = 20
        static let sectionSpacing: CGFloat = 32
        static let itemSpacing: CGFloat = 16
        static let compactSpacing: CGFloat = 12
    }
    
    // MARK: - Corner Radius - Modern Scale
    struct CornerRadius {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 10
        static let md: CGFloat = 14
        static let base: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 28
        static let xxxl: CGFloat = 32
        
        // Semantic Radii
        static let button: CGFloat = 16
        static let card: CGFloat = 26
        static let cardLarge: CGFloat = 34
        static let sheet: CGFloat = 32
        static let pill: CGFloat = 100
    }
    
    // MARK: - Shadows - Layered Depth System
    struct Shadows {
        // Shadow Layers
        static func card(color: Color = Color.black.opacity(0.08)) -> some View {
            EmptyView()
                .shadow(color: color, radius: 16, x: 0, y: 4)
                .shadow(color: color.opacity(0.5), radius: 4, x: 0, y: 2)
        }
        
        static func floating(color: Color = Color.black.opacity(0.12)) -> some View {
            EmptyView()
                .shadow(color: color, radius: 24, x: 0, y: 8)
                .shadow(color: color.opacity(0.5), radius: 8, x: 0, y: 4)
        }
        
        static func elevated(color: Color = Color.black.opacity(0.06)) -> some View {
            EmptyView()
                .shadow(color: color, radius: 12, x: 0, y: 4)
        }
        
        static func subtle(color: Color = Color.black.opacity(0.04)) -> some View {
            EmptyView()
                .shadow(color: color, radius: 8, x: 0, y: 2)
        }
        
        static func glow(color: Color) -> some View {
            EmptyView()
                .shadow(color: color.opacity(0.4), radius: 20, x: 0, y: 8)
                .shadow(color: color.opacity(0.2), radius: 40, x: 0, y: 16)
        }
        
        // Legacy Support
        static let sm: CGFloat = 2
        static let md: CGFloat = 4
        static let lg: CGFloat = 8
    }
    
    // MARK: - Animation - Fluid Motion System
    struct Animation {
        // Timing Curves
        static let fast: SwiftUI.Animation = .easeInOut(duration: 0.2)
        static let standard: SwiftUI.Animation = .easeInOut(duration: 0.3)
        static let moderate: SwiftUI.Animation = .easeInOut(duration: 0.4)
        static let slow: SwiftUI.Animation = .easeInOut(duration: 0.5)
        
        // Spring Animations
        static let spring: SwiftUI.Animation = .spring(response: 0.4, dampingFraction: 0.75, blendDuration: 0)
        static let springBouncy: SwiftUI.Animation = .spring(response: 0.5, dampingFraction: 0.7, blendDuration: 0)
        static let springSnappy: SwiftUI.Animation = .spring(response: 0.3, dampingFraction: 0.8, blendDuration: 0)
        static let springSmooth: SwiftUI.Animation = .spring(response: 0.5, dampingFraction: 0.9, blendDuration: 0)
        
        // Interaction Animations
        static let buttonPress: SwiftUI.Animation = .spring(response: 0.3, dampingFraction: 0.6)
        static let cardExpand: SwiftUI.Animation = .spring(response: 0.4, dampingFraction: 0.8)
        static let slideIn: SwiftUI.Animation = .spring(response: 0.5, dampingFraction: 0.85)
        
        // Utility
        static let instant: SwiftUI.Animation = .linear(duration: 0.001)
    }
    
    // MARK: - Layout Constants
    struct Layout {
        static let maxCardWidth: CGFloat = 430
        static let maxContentWidth: CGFloat = 600
        static let fabSize: CGFloat = 64
        static let fabOffset: CGFloat = 24
        static let tabBarHeight: CGFloat = 88
        static let headerHeight: CGFloat = 56
        static let heroHeight: CGFloat = 240
        static let minTapTarget: CGFloat = 44
    }
    
    // MARK: - Blur Effects
    struct Blur {
        static let ultraThin: Material = .ultraThinMaterial
        static let thin: Material = .thinMaterial
        static let regular: Material = .regularMaterial
        static let thick: Material = .thickMaterial
        static let ultraThick: Material = .ultraThickMaterial
    }
}

// MARK: - Color Extension for Hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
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
