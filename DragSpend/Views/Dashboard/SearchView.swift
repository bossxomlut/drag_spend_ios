import SwiftUI

struct SearchView: View {
    @EnvironmentObject var store: AppStore

    // MARK: - Search State
    @State private var searchQuery: String = ""
    @State private var selectedCategoryIds: Set<UUID> = []
    @State private var startDate: Date? = nil
    @State private var endDate: Date? = nil
    @State private var isLoading: Bool = false
    @State private var hasSearched: Bool = false
    @State private var searchResults: [Transaction] = []

    // MARK: - Date Picker State
    @State private var showStartDatePicker: Bool = false
    @State private var showEndDatePicker: Bool = false

    // MARK: - Debouncer
    @State private var searchTask: Task<Void, Never>? = nil

    private var hasFilters: Bool {
        !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty ||
        !selectedCategoryIds.isEmpty ||
        startDate != nil ||
        endDate != nil
    }

    private var groupedResults: [(String, [Transaction])] {
        let grouped = Dictionary(grouping: searchResults) { $0.date }
        return grouped.sorted { $0.key > $1.key }
    }

    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Search Bar
            searchBar

            // MARK: - Category Filter Chips
            if !store.categories.isEmpty {
                categoryChips
            }

            // MARK: - Date Range Picker
            dateRangePicker

            // MARK: - Results
            Divider()
                .padding(.top, 8)

            if isLoading {
                loadingView
            } else if hasSearched && searchResults.isEmpty {
                emptyResultsView
            } else if !hasSearched {
                searchHintView
            } else {
                resultsListView
            }
        }
        .background(Color.appSlate50)
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.appSlate400)
                    .font(.system(size: 16))

                TextField(LocalizedStringKey("Tìm theo từ khóa…"), text: $searchQuery)
                    .font(.system(size: 15))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .onChange(of: searchQuery) { _ in
                        triggerSearch()
                    }

                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.appSlate400)
                            .font(.system(size: 16))
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.appSurface)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.appSlate200, lineWidth: 1)
            )

            // Clear all filters button
            if hasFilters {
                Button {
                    clearFilters()
                } label: {
                    Text("Xóa bộ lọc")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.appIndigo)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Category Chips
    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.categories) { category in
                    let isSelected = selectedCategoryIds.contains(category.id)
                    Button {
                        toggleCategory(category.id)
                    } label: {
                        HStack(spacing: 4) {
                            Text(category.icon)
                                .font(.system(size: 14))
                            Text(category.name)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(isSelected ? Color.appIndigo.opacity(0.15) : Color.appSurface)
                        .foregroundColor(isSelected ? .appIndigo : .appSlate600)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(isSelected ? Color.appIndigo : Color.appSlate200, lineWidth: 1)
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
    }

    // MARK: - Date Range Picker
    private var dateRangePicker: some View {
        HStack(spacing: 8) {
            // Start Date
            dateChip(
                label: startDate.map { DateUtils.formatDisplay($0) } ?? String(localized: "Từ ngày"),
                isSet: startDate != nil,
                onTap: { showStartDatePicker = true },
                onClear: {
                    startDate = nil
                    triggerSearch()
                }
            )

            Image(systemName: "calendar")
                .font(.system(size: 14))
                .foregroundColor(.appSlate400)

            // End Date
            dateChip(
                label: endDate.map { DateUtils.formatDisplay($0) } ?? String(localized: "Đến ngày"),
                isSet: endDate != nil,
                onTap: { showEndDatePicker = true },
                onClear: {
                    endDate = nil
                    triggerSearch()
                }
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .sheet(isPresented: $showStartDatePicker) {
            datePickerSheet(
                title: String(localized: "Từ ngày"),
                selection: Binding(
                    get: { startDate ?? Date() },
                    set: { startDate = $0 }
                ),
                onConfirm: {
                    showStartDatePicker = false
                    triggerSearch()
                },
                onCancel: { showStartDatePicker = false }
            )
        }
        .sheet(isPresented: $showEndDatePicker) {
            datePickerSheet(
                title: String(localized: "Đến ngày"),
                selection: Binding(
                    get: { endDate ?? Date() },
                    set: { endDate = $0 }
                ),
                onConfirm: {
                    showEndDatePicker = false
                    triggerSearch()
                },
                onCancel: { showEndDatePicker = false }
            )
        }
    }

    @ViewBuilder
    private func dateChip(
        label: String,
        isSet: Bool,
        onTap: @escaping () -> Void,
        onClear: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)

                if isSet {
                    Button(action: onClear) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(isSet ? Color.appIndigo.opacity(0.15) : Color.appSlate100)
            .foregroundColor(isSet ? .appIndigo : .appSlate600)
            .cornerRadius(8)
        }
    }

    @ViewBuilder
    private func datePickerSheet(
        title: String,
        selection: Binding<Date>,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        NavigationStack {
            DatePicker(
                title,
                selection: selection,
                displayedComponents: [.date]
            )
            .datePickerStyle(.graphical)
            .environment(\.locale, DateUtils.appLocale)
            .padding()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { onConfirm() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressView()
                .scaleEffect(1.2)
            Text("Đang tìm kiếm...")
                .font(.system(size: 14))
                .foregroundColor(.appSlate400)
                .padding(.top, 8)
            Spacer()
        }
    }

    // MARK: - Empty Results
    private var emptyResultsView: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("🔍")
                .font(.system(size: 48))
            Text("Không tìm thấy giao dịch nào")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.appSlate600)
            Text("Thử thay đổi bộ lọc")
                .font(.system(size: 13))
                .foregroundColor(.appSlate400)
            Spacer()
        }
    }

    // MARK: - Search Hint
    private var searchHintView: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("🔍")
                .font(.system(size: 48))
            Text("Nhập từ khóa để tìm trong tiêu đề, ghi chú và danh mục")
                .font(.system(size: 14))
                .foregroundColor(.appSlate500)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Text("Nhiều từ: tất cả phải khớp")
                .font(.system(size: 13))
                .foregroundColor(.appSlate400)
            Spacer()
        }
    }

    // MARK: - Results List
    private var resultsListView: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(groupedResults, id: \.0) { date, transactions in
                    // Date Header
                    SearchDateHeader(
                        date: date,
                        transactions: transactions
                    )

                    // Transactions
                    ForEach(transactions) { transaction in
                        SearchTransactionRow(transaction: transaction)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Actions
    private func toggleCategory(_ categoryId: UUID) {
        if selectedCategoryIds.contains(categoryId) {
            selectedCategoryIds.remove(categoryId)
        } else {
            selectedCategoryIds.insert(categoryId)
        }
        triggerSearch()
    }

    private func clearFilters() {
        searchQuery = ""
        selectedCategoryIds = []
        startDate = nil
        endDate = nil
        searchResults = []
        hasSearched = false
        searchTask?.cancel()
    }

    private func triggerSearch() {
        searchTask?.cancel()
        searchTask = Task {
            // Debounce 300ms
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            await performSearch()
        }
    }

    private func performSearch() async {
        guard hasFilters else {
            await MainActor.run {
                searchResults = []
                hasSearched = false
            }
            return
        }

        await MainActor.run { isLoading = true }

        let results = await store.searchTransactions(
            query: searchQuery,
            categoryIds: selectedCategoryIds,
            startDate: startDate.map { DateUtils.string(from: $0) },
            endDate: endDate.map { DateUtils.string(from: $0) }
        )

        await MainActor.run {
            searchResults = results
            hasSearched = true
            isLoading = false
        }
    }
}

// MARK: - Search Date Header
struct SearchDateHeader: View {
    let date: String
    let transactions: [Transaction]

    private var displayDate: String {
        guard let d = DateUtils.dateFrom(string: date) else { return date }
        let formatter = DateFormatter()
        formatter.locale = DateUtils.appLocale
        formatter.dateFormat = "EEEE, dd/MM/yyyy"
        return formatter.string(from: d)
    }

    private var totalExpense: Double {
        transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var totalIncome: Double {
        transactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        HStack {
            Text(displayDate)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.appSlate500)

            Spacer()

            HStack(spacing: 8) {
                if totalExpense > 0 {
                    Text("-\(formatCompact(totalExpense))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.appRed)
                }
                if totalIncome > 0 {
                    Text("+\(formatCompact(totalIncome))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.appGreen)
                }
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
}

// MARK: - Search Transaction Row
struct SearchTransactionRow: View {
    let transaction: Transaction

    private var isExpense: Bool { transaction.type == .expense }
    private var accentColor: Color { isExpense ? .appRed : .appGreen }

    var body: some View {
        HStack(spacing: 0) {
            // Left accent bar
            Rectangle()
                .fill(accentColor)
                .frame(width: 3)

            // Content
            HStack(spacing: 10) {
                // Category icon
                categoryIcon

                // Title & category name
                VStack(alignment: .leading, spacing: 2) {
                    Text(transaction.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.appSlate800)
                        .lineLimit(1)

                    if let category = transaction.category {
                        Text(category.name)
                            .font(.system(size: 12))
                            .foregroundColor(.appSlate400)
                    }

                    if let note = transaction.note, !note.isEmpty {
                        Text(note)
                            .font(.system(size: 11))
                            .foregroundColor(.appSlate400)
                            .lineLimit(1)
                    }
                }

                Spacer()

                // Amount
                Text("\(isExpense ? "-" : "+")\(formatCompact(transaction.amount))")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(accentColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(Color.appSurface)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
    }

    @ViewBuilder
    private var categoryIcon: some View {
        if let category = transaction.category {
            Text(category.icon)
                .font(.system(size: 24))
                .frame(width: 36, height: 36)
                .background(Color(hex: category.color).opacity(0.15))
                .cornerRadius(8)
        } else {
            Text(isExpense ? "💸" : "💰")
                .font(.system(size: 24))
                .frame(width: 36, height: 36)
                .background(Color.appSlate200)
                .cornerRadius(8)
        }
    }
}

// MARK: - Preview
#Preview("Light") {
    SearchView()
        .environmentObject(AppStore.shared)
}

#Preview("Dark") {
    SearchView()
        .environmentObject(AppStore.shared)
        .preferredColorScheme(.dark)
}
