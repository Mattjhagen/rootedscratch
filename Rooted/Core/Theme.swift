import SwiftUI

struct Theme {
    // Curated Harmonious Palette (Spiritual, Grounded, Premium Dark/Light)
    static let forestGreen = Color(hex: "1A332C")    // Primary brand color
    static let sage = Color(hex: "4D7063")           // Secondary accent
    static let mint = Color(hex: "8AB5A3")           // Soft highlight / success
    static let charcoal = Color(hex: "0D1210")       // Sleek dark mode background
    static let sand = Color(hex: "FAF8F5")           // Soft light mode background
    static let warmGold = Color(hex: "D8B065")       // Accent for streaks and highlights
    static let mutedGray = Color(hex: "8D9C96")      // Secondary text / borders
    
    // Gradients
    static let backgroundGradient = LinearGradient(
        colors: [charcoal, Color(hex: "151D19")],
        startPoint: .top,
        endPoint: .bottom
    )
    
    static let goldGradient = LinearGradient(
        colors: [warmGold, Color(hex: "B79047")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let greenGradient = LinearGradient(
        colors: [forestGreen, sage],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Typography (Elegant Lora/Outfit-like fonts or system equivalents with tracking)
    static func headingFont(size: CGFloat) -> Font {
        Font.custom("Georgia", size: size).italic()
    }
    
    static func sansFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Font.system(size: size, weight: weight, design: .default)
    }
    
    static func scriptureFont(size: CGFloat) -> Font {
        Font.custom("Georgia", size: size)
    }
}

// SwiftUI Color extension for HEX initialization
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
            (a, r, g, b) = (1, 1, 1, 1)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
