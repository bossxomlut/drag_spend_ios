import SwiftUI
import Charts

struct ReportView: View {
    @EnvironmentObject var store: AppStore

    private var viewMonth: String { store.viewMonth }

    private var days: [Date] { DateUtils.daysInMonth(for: viewMonth) }

    private struct DayBar: Identifiable {
        let id: String
        let day: String
        let expense: Double
        let income: Double
    }

    private var dailyData: [DayBar] {
        days.map { date in
            let key = DateUtils.string(from: date)
            let txns = store.transactionsByDate[key] ?? []
            return DayBar(
                id: key,
                day: "\(Calendar.current.component(.day, from: date))",
                expense: txns.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount },
                income: txns.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
            )
        }
    }

    struct CategorySlice: Identifiable {
        let id: String
        let name: String
        let icon: String
        let value: Double
        let color: Color
    }

    private var categoryData: [CategorySlice] {
        var map: [String: CategorySlice] = [:]
        for (date, txns) in store.transactionsByDate {
            guard date.hasPrefix(viewMonth) else { continue }
            txns.filter { $0.type == .expense }.forEach { t in
                let key = t.categoryId?.uuidString ?? "__none__"
                if var existing = map[key] {
                    map[key] = CategorySlice(id: existing.id, name: existing.name, icon: existing.icon, value: existing.value + t.amount, color: existing.color)
                } else {
                    map[key] = CategorySlice(
                        id: key,
                        name: t.category?.name ?? "Khác",
                        icon: t.category?.icon ?? "📦",
                        value: t.amount,
                        color: Color(hex: t.category?.color ?? "#6366f1")
                    )
                }
            }
        }
        return Array(map.values).sorted(by: { $0.value > $1.value })
    }

    private var stats: (totalExpense: Double, totalIncome: Double, avgDaily: Double, maxDay: DayBar?, activeDays: Int) {
        let dominated = dailyData.filter { $0.expense > 0 }
        let totalExpense = dominated.reduce(0) { $0 + $1.expense }
        let totalIncome = dailyData.reduce(0) { $0 + $1.income }
        let maxDay = dailyData.max(by: { $0.expense < $1.expense })
        return (
            totalExpense,
            totalIncome,
            dominated.isEmpty ? 0 : totalExpense / Double(dominated.count),
            maxDay,
            dominated.count
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Month navigation
                monthNav
                    .padding(.horizontal, 16)
                    .padding(.top, 4)

                if !dailyData.contains(where: { $0.expense > 0 || $0.income > 0 }) {
                    emptyState
                } else {
                    let s = stats

                    // Quick stats
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        StatCard(label: "Chi tiêu TB/ngày", value: formatCompact(s.avgDaily),
                                 sub: String(format: NSLocalizedString("%d ngày có chi tiêu", comment: ""), s.activeDays),
                                 icon: "sum", color: Color.appIndigo)
                        StatCard(label: "Ngày nhiều nhất", value: s.maxDay.map { formatCompact($0.expense) } ?? "—",
                                 sub: s.maxDay.map { String(format: NSLocalizedString("Ngày %@", comment: ""), $0.day) } ?? "",
                                 icon: "flame.fill", color: .orange)
                        StatCard(label: "Tổng chi tiêu", value: "-\(formatCompact(s.totalExpense))",
                                 sub: nil, icon: "arrow.down.circle.fill", color: .red)
                        StatCard(label: "Tổng thu nhập", value: "+\(formatCompact(s.totalIncome))",
                                 sub: nil, icon: "arrow.up.circle.fill", color: .green)
                    }
                    .padding(.horizontal, 14)

                    // Daily bar chart
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CHI TIÊU THEO NGÀY")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color.appSlate400)
                            .tracking(0.6)

                        Chart(dailyData) { bar in
                            BarMark(
                                x: .value("Ngày", bar.day),
                                y: .value("Chi tiêu", bar.expense)
                            )
                            .foregroundStyle(Color.red.opacity(0.65))
                            .cornerRadius(3)
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { val in
                                if let d = val.as(Double.self) {
                                    AxisValueLabel { Text(formatCompact(d)).font(.system(size: 9)) }
                                    AxisGridLine()
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: 5)) { val in
                                if let s = val.as(String.self) {
                                    AxisValueLabel { Text(s).font(.system(size: 9)) }
                                }
                            }
                        }
                        .frame(height: 140)
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 14)

                    // Category breakdown
                    if !categoryData.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("CHI TIÊU THEO DANH MỤC")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(Color.appSlate400)
                                .tracking(0.6)

                            let total = categoryData.reduce(0) { $0 + $1.value }
                            ForEach(categoryData.prefix(8)) { cat in
                                CategoryBar(slice: cat, total: total)
                            }
                        }
                        .padding(14)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 14)
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .background(Color.appSlate50)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.bar")
                .font(.system(size: 40))
                .foregroundColor(Color.appSlate400.opacity(0.4))
            Text("Chưa có dữ liệu tháng này")
                .font(.subheadline)
                .foregroundColor(Color.appSlate400)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var monthNav: some View {
        HStack {
            Button {
                if let firstDay = DateUtils.dateFrom(string: "\(viewMonth)-01"),
                   let prev = Calendar.current.date(byAdding: .month, value: -1, to: firstDay) {
                    store.viewMonth = DateUtils.monthString(from: prev)
                    Task { await store.loadMonthlyTransactions(for: store.viewMonth) }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .navigationChevronStyle()
            }

            Spacer()

            Text(String(format: NSLocalizedString("Báo cáo · %@", comment: ""), DateUtils.displayMonth(viewMonth)))
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color.appSlate700)

            Spacer()

            Button {
                if let firstDay = DateUtils.dateFrom(string: "\(viewMonth)-01"),
                   let next = Calendar.current.date(byAdding: .month, value: 1, to: firstDay) {
                    store.viewMonth = DateUtils.monthString(from: next)
                    Task { await store.loadMonthlyTransactions(for: store.viewMonth) }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .navigationChevronStyle()
            }
        }
    }
}

// MARK: - Subviews

private struct StatCard: View {
    let label: LocalizedStringKey
    let value: String
    let sub: String?
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundColor(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Color.appSlate600)
            if let s = sub {
                Text(s)
                    .font(.system(size: 10))
                    .foregroundColor(Color.appSlate400)
            }
        }
        .padding(12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct CategoryBar: View {
    let slice: ReportView.CategorySlice
    let total: Double

    var ratio: CGFloat { total > 0 ? CGFloat(slice.value / total) : 0 }

    var body: some View {
        HStack(spacing: 10) {
            Text(slice.icon)
                .font(.system(size: 18))
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(slice.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.appSlate700)
                    Spacer()
                    Text(formatCompact(slice.value))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color.appSlate700)
                    Text(String(format: "%.0f%%", ratio * 100))
                        .font(.caption)
                        .foregroundColor(Color.appSlate400)
                        .frame(width: 32, alignment: .trailing)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.appSlate100)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(slice.color.opacity(0.8))
                            .frame(width: geo.size.width * ratio)
                    }
                }
                .frame(height: 5)
            }
        }
    }
}

private extension View {
    func navigationChevronStyle() -> some View {
        self
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Color.appSlate600)
            .frame(width: 32, height: 32)
            .background(Color.appSlate100)
            .clipShape(Circle())
    }
}

// Expose the CategorySlice type
extension ReportView {}
