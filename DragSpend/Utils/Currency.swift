import Foundation

// MARK: - VND compact formatting

/// Format a Double as compact Vietnamese currency: 35000 → "35k", 1500000 → "1.5tr"
func formatCompact(_ amount: Double) -> String {
    if amount >= 1_000_000 {
        let val = amount / 1_000_000
        return val.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(val))tr"
            : String(format: "%.1ftr", val)
    }
    if amount >= 1_000 {
        let val = amount / 1_000
        return val.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(val))k"
            : String(format: "%.1fk", val)
    }
    return "\(Int(amount))"
}

/// Full VND format with thousands separator: 1500000 → "1.500.000 ₫"
func formatVND(_ amount: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.groupingSeparator = "."
    formatter.maximumFractionDigits = 0
    let formatted = formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))"
    return "\(formatted) ₫"
}

/// Parse compact string to Double: "25k" → 25000, "1.5tr" → 1500000
func parseCompact(_ value: String) -> Double {
    let trimmed = value.trimmingCharacters(in: .whitespaces).lowercased()
    if trimmed.hasSuffix("tr") {
        let num = trimmed.dropLast(2)
        return (Double(num) ?? 0) * 1_000_000
    }
    if trimmed.hasSuffix("m") {
        let num = trimmed.dropLast(1)
        return (Double(num) ?? 0) * 1_000_000
    }
    if trimmed.hasSuffix("k") {
        let num = trimmed.dropLast(1)
        return (Double(num) ?? 0) * 1_000
    }
    let digitsOnly = trimmed.filter { $0.isNumber || $0 == "." }
    return Double(digitsOnly) ?? 0
}
