import Foundation

// MARK: - Currency configuration

enum CurrencyFormat {
    /// Suffix dùng cho hàng triệu: "m"
    static let millionSuffix = "m"
    /// Suffix dùng cho hàng nghìn: "k"
    static let thousandSuffix = "k"
    /// Ký hiệu tiền tệ
    static let symbol = "₫"

    // MARK: Compact — 35000 → "35k", 1500000 → "1.5m"
    static func compact(_ amount: Double) -> String {
        if amount >= 1_000_000 {
            let val = amount / 1_000_000
            return val.truncatingRemainder(dividingBy: 1) == 0
                ? "\(Int(val))\(millionSuffix)"
                : String(format: "%.1f\(millionSuffix)", val)
        }
        if amount >= 1_000 {
            let val = amount / 1_000
            return val.truncatingRemainder(dividingBy: 1) == 0
                ? "\(Int(val))\(thousandSuffix)"
                : String(format: "%.1f\(thousandSuffix)", val)
        }
        return "\(Int(amount))"
    }

    // MARK: Full — 1500000 → "1.500.000 ₫"
    static func full(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.maximumFractionDigits = 0
        let formatted = formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))"
        return "\(formatted) \(symbol)"
    }

    // MARK: Parse — "25k" → 25000, "1.5m" → 1500000
    static func parse(_ value: String) -> Double {
        let trimmed = value.trimmingCharacters(in: .whitespaces).lowercased()
        if trimmed.hasSuffix(millionSuffix) {
            let num = trimmed.dropLast(millionSuffix.count)
            return (Double(num) ?? 0) * 1_000_000
        }
        if trimmed.hasSuffix(thousandSuffix) {
            let num = trimmed.dropLast(thousandSuffix.count)
            return (Double(num) ?? 0) * 1_000
        }
        let digitsOnly = trimmed.filter { $0.isNumber || $0 == "." }
        return Double(digitsOnly) ?? 0
    }
}

// MARK: - Convenience aliases (backward compatibility)

func formatCompact(_ amount: Double) -> String { CurrencyFormat.compact(amount) }
func formatVND(_ amount: Double) -> String { CurrencyFormat.full(amount) }
func parseCompact(_ value: String) -> Double { CurrencyFormat.parse(value) }
