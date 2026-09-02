import SwiftUI

// MARK: - Design System

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var isDarkMode: Bool {
        didSet {
            UserDefaults.standard.set(isDarkMode, forKey: "isDarkMode")
        }
    }

    private init() {
        if UserDefaults.standard.object(forKey: "isDarkMode") == nil {
            isDarkMode = true
        } else {
            isDarkMode = UserDefaults.standard.bool(forKey: "isDarkMode")
        }
    }
}

struct GlassTheme {
    // MARK: - Adaptive Gradients
    
    static func backgroundGradient(isDark: Bool) -> LinearGradient {
        isDark ?
        LinearGradient(
            gradient: Gradient(colors: [
                Color.black,          // Pure Black
                Color(hex: "0A0A0A"), // Near Black
                Color(hex: "141414")  // Slightly lighter black
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ) :
        LinearGradient(
            gradient: Gradient(colors: [
                Color(hex: "F5F7FA"), // Light Grey-White
                Color(hex: "E8EEF2")  // Soft Blue-Grey
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    static func cardGradient(isDark: Bool) -> LinearGradient {
        isDark ?
        LinearGradient(
            gradient: Gradient(colors: [
                Color.white.opacity(0.15),
                Color.white.opacity(0.05)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ) :
        LinearGradient(
            gradient: Gradient(colors: [
                Color.white.opacity(0.6),
                Color.white.opacity(0.3)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    // MARK: - Adaptive Colors
    
    static func textPrimary(isDark: Bool) -> Color {
        isDark ? .white : Color(hex: "1A2A3A")
    }
    
    static func textSecondary(isDark: Bool) -> Color {
        isDark ? Color.white.opacity(0.7) : Color(hex: "1A2A3A").opacity(0.6)
    }
    
    // Accents remain the same to maintain brand identity
    static let accentGradient = LinearGradient(
        gradient: Gradient(colors: [
            Color(hex: "00C6FF"),
            Color(hex: "0072FF")
        ]),
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let success = Color(hex: "00FF9D") // Neon Green (Dark) / Emerald (Light could be tweaked)
    static let error = Color(hex: "FF4B4B")
    
    // MARK: - Glass Modifier
    
    struct GlassModifier: ViewModifier {
        var cornerRadius: CGFloat = 20
        @EnvironmentObject var themeManager: ThemeManager
        
        func body(content: Content) -> some View {
            content
                .background(.ultraThinMaterial)
                .background(GlassTheme.cardGradient(isDark: themeManager.isDarkMode))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    themeManager.isDarkMode ? .white.opacity(0.3) : .white.opacity(0.8),
                                    themeManager.isDarkMode ? .white.opacity(0.05) : .white.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: themeManager.isDarkMode ? Color.black.opacity(0.3) : Color.blue.opacity(0.1),
                    radius: 15, x: 0, y: 10
                )
        }
    }
}

extension View {
    func glassEffect(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassTheme.GlassModifier(cornerRadius: cornerRadius))
    }
}

// Keep existing Color extension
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
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
