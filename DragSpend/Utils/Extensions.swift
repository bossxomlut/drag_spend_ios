import SwiftUI

// MARK: - Color from hex string

// MARK: - UIColor hex helper (used by adaptive palette)
private extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(red: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: CGFloat(a)/255)
    }
}

extension Color {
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

    // App palette — adaptive light/dark
    private static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(hex: dark) : UIColor(hex: light) })
    }

    static let appIndigo  = adaptive(light: "#4f46e5", dark: "#6366f1")
    static let appSlate50  = adaptive(light: "#f8fafc", dark: "#0f172a")
    static let appSlate100 = adaptive(light: "#f1f5f9", dark: "#1e293b")
    static let appSlate200 = adaptive(light: "#e2e8f0", dark: "#334155")
    static let appSlate400 = adaptive(light: "#94a3b8", dark: "#64748b")
    static let appSlate600 = adaptive(light: "#475569", dark: "#94a3b8")
    static let appSlate700 = adaptive(light: "#334155", dark: "#cbd5e1")
    static let appSlate800 = adaptive(light: "#1e293b", dark: "#f1f5f9")
    static let appRed      = Color(hex: "#ef4444")
    static let appGreen    = Color(hex: "#22c55e")
    /// Card / sheet surface — white in light mode, slate-800 in dark mode.
    static let appSurface  = adaptive(light: "#ffffff", dark: "#1e293b")
}

// MARK: - View modifiers

extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    func dismissKeyboardOnTap() -> some View {
        simultaneousGesture(
            TapGesture().onEnded { _ in
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        )
    }

    func cardStyle() -> some View {
        self
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Localization helper for non-SwiftUI contexts (notifications, etc.)

/// Looks up a localized string using the in-app language setting.
/// Use this for strings outside SwiftUI views (e.g. notification content).
/// SwiftUI Text() views are handled automatically via .environment(\.locale, ...).
func L(_ key: String) -> String {
    let lang = UserDefaults.standard.string(forKey: "appLanguage") ?? "vi"
    guard
        let path = Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: lang),
        let dict = NSDictionary(contentsOfFile: path) as? [String: String],
        let value = dict[key]
    else { return key }
    return value
}
