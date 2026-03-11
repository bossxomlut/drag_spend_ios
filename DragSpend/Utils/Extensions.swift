import SwiftUI

// MARK: - Color from hex string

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

    // App palette
    static let appIndigo = Color(hex: "#4f46e5")
    static let appSlate50 = Color(hex: "#f8fafc")
    static let appSlate100 = Color(hex: "#f1f5f9")
    static let appSlate200 = Color(hex: "#e2e8f0")
    static let appSlate400 = Color(hex: "#94a3b8")
    static let appSlate600 = Color(hex: "#475569")
    static let appSlate700 = Color(hex: "#334155")
    static let appSlate800 = Color(hex: "#1e293b")
    static let appRed = Color(hex: "#ef4444")
    static let appGreen = Color(hex: "#22c55e")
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
            .background(Color.white)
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
