import SwiftUI
import Charts

struct ReportView: View {
    @EnvironmentObject var store: AppStore

    // MARK: - Selection State
    @State private var selectedDayBar: DayBar? = nil
    @State private var selectedCategory: CategorySlice? = nil
    @State private var showCategoryDetail: Bool = false
    @State private var showMonthPicker: Bool = false

    private var viewMonth: String { store.viewMonth }

    private var days: [Date] { DateUtils.daysInMonth(for: viewMonth) }

    struct DayBar: Identifiable, Equatable {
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

                    // Daily bar chart - INTERACTIVE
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
                            .foregroundStyle(selectedDayBar?.id == bar.id ? Color.appIndigo : Color.red.opacity(0.65))
                            .cornerRadius(3)

                            // Show rule line for selected bar
                            if selectedDayBar?.id == bar.id {
                                RuleMark(x: .value("Ngày", bar.day))
                                    .foregroundStyle(Color.appIndigo.opacity(0.3))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                                    .annotation(position: .top, alignment: .center, spacing: 4) {
                                        DayChartTooltip(bar: bar)
                                    }
                            }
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
                        .chartOverlay { proxy in
                            GeometryReader { geo in
                                Rectangle()
                                    .fill(.clear)
                                    .contentShape(Rectangle())
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let x = value.location.x - geo[proxy.plotAreaFrame].origin.x
                                                if let day: String = proxy.value(atX: x) {
                                                    if let bar = dailyData.first(where: { $0.day == day }) {
                                                        selectedDayBar = bar
                                                    }
                                                }
                                            }
                                            .onEnded { _ in
                                                // Navigate to selected day
                                                if let bar = selectedDayBar {
                                                    store.selectedDate = bar.id
                                                }
                                            }
                                    )
                                    .onTapGesture { location in
                                        let x = location.x - geo[proxy.plotAreaFrame].origin.x
                                        if let day: String = proxy.value(atX: x) {
                                            if let bar = dailyData.first(where: { $0.day == day }) {
                                                selectedDayBar = bar
                                                // Navigate to that day
                                                store.selectedDate = bar.id
                                            }
                                        }
                                    }
                            }
                        }
                        .frame(height: 160)

                        // Hint text
                        if selectedDayBar == nil {
                            Text("Chạm vào cột để xem chi tiết ngày")
                                .font(.system(size: 10))
                                .foregroundColor(Color.appSlate400)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 14)

                    // Category breakdown - INTERACTIVE
                    if !categoryData.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("CHI TIÊU THEO DANH MỤC")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(Color.appSlate400)
                                .tracking(0.6)

                            let total = categoryData.reduce(0) { $0 + $1.value }
                            ForEach(categoryData.prefix(8)) { cat in
                                CategoryBar(
                                    slice: cat,
                                    total: total,
                                    isSelected: selectedCategory?.id == cat.id
                                )
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedCategory = cat
                                        showCategoryDetail = true
                                    }
                                }
                            }

                            // Hint text
                            Text("Chạm vào danh mục để xem chi tiết")
                                .font(.system(size: 10))
                                .foregroundColor(Color.appSlate400)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 4)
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
        .sheet(isPresented: $showCategoryDetail) {
            if let cat = selectedCategory {
                CategoryDetailSheet(
                    category: cat,
                    viewMonth: viewMonth,
                    transactions: transactionsForCategory(cat)
                )
            }
        }
    }

    // MARK: - Helper functions
    private func transactionsForCategory(_ category: CategorySlice) -> [Transaction] {
        var result: [Transaction] = []
        for (date, txns) in store.transactionsByDate {
            guard date.hasPrefix(viewMonth) else { continue }
            let filtered = txns.filter { t in
                t.type == .expense &&
                (category.id == "__none__" ? t.categoryId == nil : t.categoryId?.uuidString == category.id)
            }
            result.append(contentsOf: filtered)
        }
        return result.sorted { $0.date > $1.date }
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

            // Tappable month label
            Button {
                showMonthPicker = true
            } label: {
                HStack(spacing: 4) {
                    Text(String(format: NSLocalizedString("Báo cáo · %@", comment: ""), DateUtils.displayMonth(viewMonth)))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.appSlate700)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color.appSlate400)
                }
            }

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
        .sheet(isPresented: $showMonthPicker) {
            MonthPickerSheet(
                selectedMonth: viewMonth,
                onSelect: { newMonth in
                    store.viewMonth = newMonth
                    Task { await store.loadMonthlyTransactions(for: newMonth) }
                    showMonthPicker = false
                }
            )
            .presentationDetents([.medium])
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
    var isSelected: Bool = false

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
                            .fill(slice.color.opacity(isSelected ? 1.0 : 0.8))
                            .frame(width: geo.size.width * ratio)
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(8)
        .background(isSelected ? slice.color.opacity(0.1) : Color.clear)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? slice.color : Color.clear, lineWidth: 1.5)
        )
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

// MARK: - Day Chart Tooltip
private struct DayChartTooltip: View {
    let bar: ReportView.DayBar

    var body: some View {
        VStack(alignment: .center, spacing: 2) {
            Text("Ngày \(bar.day)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white)

            if bar.expense > 0 {
                Text("-\(formatCompact(bar.expense))")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.red.opacity(0.9))
            }

            if bar.income > 0 {
                Text("+\(formatCompact(bar.income))")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.green.opacity(0.9))
            }

            Text("Chạm để xem")
                .font(.system(size: 8))
                .foregroundColor(.white.opacity(0.7))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.appSlate800)
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Category Detail Sheet
private struct CategoryDetailSheet: View {
    let category: ReportView.CategorySlice
    let viewMonth: String
    let transactions: [Transaction]

    @Environment(\.dismiss) private var dismiss

    private var groupedByDate: [(String, [Transaction])] {
        let grouped = Dictionary(grouping: transactions) { $0.date }
        return grouped.sorted { $0.key > $1.key }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Summary header
                    VStack(spacing: 8) {
                        Text(category.icon)
                            .font(.system(size: 48))

                        Text(category.name)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Color.appSlate800)

                        Text(formatVND(category.value))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(category.color)

                        Text("\(transactions.count) giao dịch trong \(DateUtils.displayMonth(viewMonth))")
                            .font(.system(size: 13))
                            .foregroundColor(Color.appSlate500)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(category.color.opacity(0.1))
                    .cornerRadius(16)
                    .padding(.horizontal, 16)

                    // Transaction list grouped by date
                    if transactions.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "tray")
                                .font(.system(size: 40))
                                .foregroundColor(Color.appSlate400)
                            Text("Không có giao dịch nào")
                                .font(.system(size: 14))
                                .foregroundColor(Color.appSlate400)
                        }
                        .padding(.vertical, 40)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(groupedByDate, id: \.0) { date, txns in
                                VStack(alignment: .leading, spacing: 8) {
                                    // Date header
                                    Text(DateUtils.displayShortDate(date))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(Color.appSlate500)
                                        .padding(.horizontal, 16)

                                    // Transactions for this date
                                    ForEach(txns) { txn in
                                        CategoryTransactionRow(transaction: txn, categoryColor: category.color)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, 30)
            }
            .background(Color.appSlate50)
            .navigationTitle(category.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Category Transaction Row
private struct CategoryTransactionRow: View {
    let transaction: Transaction
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 12) {
            // Left accent
            Rectangle()
                .fill(categoryColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.appSlate800)
                    .lineLimit(1)

                if let note = transaction.note, !note.isEmpty {
                    Text(note)
                        .font(.system(size: 11))
                        .foregroundColor(Color.appSlate400)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text("-\(formatCompact(transaction.amount))")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.red)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.appSurface)
        .cornerRadius(10)
    }
}

// MARK: - Month Picker Sheet
private struct MonthPickerSheet: View {
    let selectedMonth: String
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    // Generate months: current year + past 5 years
    private var months: [(year: Int, months: [String])] {
        let calendar = Calendar.current
        let today = Date()
        let currentYear = calendar.component(.year, from: today)
        let currentMonth = calendar.component(.month, from: today)

        var result: [(Int, [String])] = []

        // Current year months (up to current month)
        var currentYearMonths: [String] = []
        for month in 1...currentMonth {
            currentYearMonths.append(String(format: "%d-%02d", currentYear, month))
        }
        result.append((currentYear, currentYearMonths.reversed()))

        // Past 5 years (all 12 months each)
        for yearOffset in 1...5 {
            let year = currentYear - yearOffset
            var yearMonths: [String] = []
            for month in 1...12 {
                yearMonths.append(String(format: "%d-%02d", year, month))
            }
            result.append((year, yearMonths.reversed()))
        }

        return result
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(months, id: \.year) { year, monthList in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(String(year))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Color.appSlate600)
                                    .padding(.horizontal, 16)

                                LazyVGrid(columns: [
                                    GridItem(.flexible()),
                                    GridItem(.flexible()),
                                    GridItem(.flexible())
                                ], spacing: 10) {
                                    ForEach(monthList, id: \.self) { month in
                                        let isSelected = month == selectedMonth
                                        Button {
                                            onSelect(month)
                                        } label: {
                                            Text(monthDisplayShort(month))
                                                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                                                .foregroundColor(isSelected ? .white : Color.appSlate700)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 12)
                                                .background(isSelected ? Color.appIndigo : Color.appSurface)
                                                .cornerRadius(10)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(isSelected ? Color.appIndigo : Color.appSlate200, lineWidth: 1)
                                                )
                                        }
                                        .id(month)
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                    }
                    .padding(.vertical, 16)
                }
                .onAppear {
                    // Scroll to selected month with animation
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            scrollProxy.scrollTo(selectedMonth, anchor: .center)
                        }
                    }
                }
            }
            .background(Color.appSlate50)
            .navigationTitle(LocalizedStringKey("Chọn tháng"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    private func monthDisplayShort(_ yearMonth: String) -> String {
        guard let firstDay = DateUtils.dateFrom(string: "\(yearMonth)-01") else { return yearMonth }
        let formatter = DateFormatter()
        formatter.locale = DateUtils.appLocale
        formatter.dateFormat = "MMM"
        return formatter.string(from: firstDay).capitalized
    }
}
