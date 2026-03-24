import Foundation

enum DateUtils {
    /// Returns the locale matching the user’s in-app language setting.
    static var appLocale: Locale {
        let lang = UserDefaults.standard.string(forKey: "appLanguage") ?? "vi"
        return lang == "en" ? Locale(identifier: "en_US") : Locale(identifier: "vi_VN")
    }

    private static let yyyyMMdd: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let yyyyMM: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    static func todayString() -> String {
        yyyyMMdd.string(from: Date())
    }

    static func currentMonthString() -> String {
        yyyyMM.string(from: Date())
    }

    static func dateFrom(string: String) -> Date? {
        yyyyMMdd.date(from: string)
    }

    static func string(from date: Date) -> String {
        yyyyMMdd.string(from: date)
    }

    static func monthString(from date: Date) -> String {
        yyyyMM.string(from: date)
    }

    static func yesterday(from dateString: String) -> String? {
        guard let date = dateFrom(string: dateString) else { return nil }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date)!
        return string(from: yesterday)
    }

    static func endOfMonth(_ date: Date) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month], from: date)
        components.month! += 1
        components.day = 0
        return calendar.date(from: components) ?? date
    }

    static func daysInMonth(for yearMonth: String) -> [Date] {
        guard let firstDay = dateFrom(string: "\(yearMonth)-01") else { return [] }
        let calendar = Calendar.current
        let range = calendar.range(of: .day, in: .month, for: firstDay)!
        return range.compactMap { day -> Date? in
            calendar.date(bySetting: .day, value: day, of: firstDay)
        }
    }

    /// Calendar grid cells (Mon–Sun, filling weeks)
    static func calendarGrid(for yearMonth: String) -> [Date?] {
        guard let firstDay = dateFrom(string: "\(yearMonth)-01") else { return [] }
        let calendar = Calendar.current
        let lastDay = endOfMonth(firstDay)

        // Weekday of first day (Mon=1 ... Sun=7)
        var firstWeekday = calendar.component(.weekday, from: firstDay) - 1 // 0=Sun
        firstWeekday = firstWeekday == 0 ? 6 : firstWeekday - 1 // Convert to Mon=0

        var cells: [Date?] = Array(repeating: nil, count: firstWeekday)
        var current = firstDay
        while current <= lastDay {
            cells.append(current)
            current = calendar.date(byAdding: .day, value: 1, to: current)!
        }
        // Pad to full weeks
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    static func displayDayName(_ dateString: String) -> String {
        guard let date = dateFrom(string: dateString) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date).capitalized
    }

    static func displayFullDate(_ dateString: String) -> String {
        guard let date = dateFrom(string: dateString) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date)
    }

    static func displayShortDate(_ dateString: String) -> String {
        guard let date = dateFrom(string: dateString) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.dateFormat = "d/MM (EEE)"
        return formatter.string(from: date)
    }

    static func displayMonth(_ yearMonth: String) -> String {
        guard let firstDay = dateFrom(string: "\(yearMonth)-01") else { return "" }
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: firstDay).capitalized
    }

    static func isToday(_ dateString: String) -> Bool {
        dateString == todayString()
    }

    static func addDays(_ dateString: String, days: Int) -> String {
        guard let date = dateFrom(string: dateString) else { return dateString }
        let newDate = Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
        return string(from: newDate)
    }

    /// Format Date for display (dd/MM/yyyy)
    static func formatDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: date)
    }
}
