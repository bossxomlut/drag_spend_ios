import SwiftUI

struct MonthlyCalendarView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var debouncer = Debouncer()

    private var viewMonth: String { store.viewMonth }

    private var calendarCells: [Date?] {
        DateUtils.calendarGrid(for: viewMonth)
    }

    private var monthStats: (income: Double, expense: Double) {
        var inc: Double = 0
        var exp: Double = 0
        for (date, txns) in store.transactionsByDate {
            guard date.hasPrefix(viewMonth) else { continue }
            txns.forEach {
                if $0.type == .income { inc += $0.amount } else { exp += $0.amount }
            }
        }
        return (inc, exp)
    }

    private func dayData(_ date: Date) -> (income: Double, expense: Double) {
        let key = DateUtils.string(from: date)
        let txns = store.transactionsByDate[key] ?? []
        return (
            txns.filter { $0.type == .income }.reduce(0) { $0 + $1.amount },
            txns.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Month navigation
                monthNav

                // Day-of-week headers
                HStack(spacing: 0) {
                    ForEach(["T2", "T3", "T4", "T5", "T6", "T7", "CN"], id: \.self) { d in
                        Text(d)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color.appSlate400)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                }
                .padding(.horizontal, 12)

                // Calendar grid
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 2) {
                    ForEach(Array(calendarCells.enumerated()), id: \.offset) { _, dateOpt in
                        if let date = dateOpt {
                            DayCell(
                                date: date,
                                isSelected: DateUtils.string(from: date) == store.selectedDate,
                                isToday: DateUtils.isToday(DateUtils.string(from: date)),
                                isInMonth: DateUtils.string(from: date).hasPrefix(viewMonth),
                                data: dayData(date)
                            )
                            .onTapGesture {
                                store.selectedDate = DateUtils.string(from: date)
                                let newMonth = DateUtils.monthString(from: date)
                                if newMonth != store.viewMonth {
                                    store.viewMonth = newMonth
                                }
                            }
                        } else {
                            Color.clear.frame(height: 52)
                        }
                    }
                }
                .padding(.horizontal, 10)

                Divider().padding(.vertical, 12)

                // Monthly summary
                let stats = monthStats
                VStack(spacing: 10) {
                    let parts = store.viewMonth.split(separator: "-")
                    let monthLabel = parts.count == 2 ? "Tháng \(parts[1])/\(parts[0])" : store.viewMonth
                    Text("TỔNG \(monthLabel.uppercased())")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color.appSlate400)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)

                    HStack(spacing: 10) {
                        MonthStatCard(
                            label: "Thu nhập",
                            value: "+\(formatCompact(stats.income))",
                            icon: "arrow.up.circle.fill",
                            color: .green
                        )
                        MonthStatCard(
                            label: "Chi tiêu",
                            value: "-\(formatCompact(stats.expense))",
                            icon: "arrow.down.circle.fill",
                            color: .red
                        )
                    }
                    .padding(.horizontal, 14)

                    let net = stats.income - stats.expense
                    HStack {
                        Text("Số dư")
                            .font(.system(size: 13))
                            .foregroundColor(Color.appSlate600)
                        Spacer()
                        Text("\(net >= 0 ? "+" : "")\(formatCompact(net))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(net >= 0 ? .green : .red)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 14)
                }
                .padding(.bottom, 20)
            }
        }
        .background(Color.appSlate50)
    }

    private var monthNav: some View {
        HStack {
            Button {
                if let firstDay = DateUtils.dateFrom(string: "\(viewMonth)-01"),
                   let prev = Calendar.current.date(byAdding: .month, value: -1, to: firstDay) {
                    store.viewMonth = DateUtils.monthString(from: prev)
                    debouncer.schedule { await store.loadMonthlyTransactions(for: store.viewMonth) }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.appSlate600)
                    .frame(width: 32, height: 32)
                    .background(Color.appSlate100)
                    .clipShape(Circle())
            }

            Spacer()

            Text(DateUtils.displayMonth(viewMonth))
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color.appSlate700)

            Spacer()

            Button {
                if let firstDay = DateUtils.dateFrom(string: "\(viewMonth)-01"),
                   let next = Calendar.current.date(byAdding: .month, value: 1, to: firstDay) {
                    store.viewMonth = DateUtils.monthString(from: next)
                    debouncer.schedule { await store.loadMonthlyTransactions(for: store.viewMonth) }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.appSlate600)
                    .frame(width: 32, height: 32)
                    .background(Color.appSlate100)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.appSurface)
    }
}

// MARK: - Day Cell

private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let isInMonth: Bool
    let data: (income: Double, expense: Double)

    var hasData: Bool { data.income > 0 || data.expense > 0 }

    var body: some View {
        VStack(spacing: 3) {
            Text(Calendar.current.component(.day, from: date), format: .number)
                .font(.system(size: 13, weight: isToday || isSelected ? .bold : .regular))
                .foregroundColor(cellTextColor)

            if hasData && isInMonth {
                HStack(spacing: 2) {
                    if data.expense > 0 {
                        Circle()
                            .fill(isSelected ? Color.red.opacity(0.7) : Color.red)
                            .frame(width: 4, height: 4)
                    }
                    if data.income > 0 {
                        Circle()
                            .fill(isSelected ? Color.green.opacity(0.7) : Color.green)
                            .frame(width: 4, height: 4)
                    }
                }
            } else {
                Color.clear.frame(height: 4)
            }
        }
        .frame(height: 48)
        .frame(maxWidth: .infinity)
        .background(cellBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .opacity(isInMonth ? 1 : 0.3)
    }

    private var cellBackground: Color {
        if isSelected { return Color.appIndigo }
        if isToday { return Color.appIndigo.opacity(0.1) }
        return Color.clear
    }

    private var cellTextColor: Color {
        if isSelected { return .white }
        if isToday { return Color.appIndigo }
        return Color.appSlate600
    }
}

// MARK: - Month stat card

private struct MonthStatCard: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(Color.appSlate600)
                Text(value)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(color)
            }
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
        .frame(maxWidth: .infinity)
    }
}
