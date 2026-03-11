import SwiftUI

struct SelectedDayView: View {
    @EnvironmentObject var store: AppStore
    @Binding var isDropTargeted: Bool
    @State private var editingTransaction: Transaction? = nil
    @State private var deleteTarget: Transaction? = nil
    @State private var isCopying = false

    var transactions: [Transaction] {
        store.transactionsByDate[store.selectedDate] ?? []
    }
    var expenses: [Transaction] { transactions.filter { $0.type == .expense } }
    var incomes: [Transaction] { transactions.filter { $0.type == .income } }
    var totalExpense: Double { expenses.reduce(0) { $0 + $1.amount } }
    var totalIncome: Double { incomes.reduce(0) { $0 + $1.amount } }
    var net: Double { totalIncome - totalExpense }

    var body: some View {
        VStack(spacing: 0) {
            // ── Day header ────────────────────────────────────────
            dayHeader

            // ── Transactions list ─────────────────────────────────
            ZStack {
                if transactions.isEmpty {
                    emptyState
                } else {
                    transactionsList
                }

                // Drop highlight overlay
                if isDropTargeted {
                    RoundedRectangle(cornerRadius: 0)
                        .fill(Color.appIndigo.opacity(0.08))
                        .overlay(
                            VStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(Color.appIndigo)
                                Text("Thả để thêm giao dịch")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(Color.appIndigo)
                            }
                        )
                        .ignoresSafeArea(edges: .bottom)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            Task { await store.loadTransactions(for: store.selectedDate) }
        }
        .onChange(of: store.selectedDate) { newDate in
            Task { await store.loadTransactions(for: newDate) }
        }
        .sheet(item: $editingTransaction) { txn in
            EditTransactionSheet(transaction: txn)
        }
        .alert("Xóa giao dịch", isPresented: Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )) {
            Button("Xóa", role: .destructive) {
                if let t = deleteTarget {
                    Task { try? await store.deleteTransaction(id: t.id, date: t.date) }
                }
                deleteTarget = nil
            }
            Button("Hủy", role: .cancel) { deleteTarget = nil }
        } message: {
            Text("Bạn có chắc muốn xóa giao dịch này?")
        }
    }

    // MARK: - Subviews

    private var dayHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                // Prev day
                Button {
                    store.selectedDate = DateUtils.addDays(store.selectedDate, days: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.appSlate600)
                        .frame(width: 32, height: 32)
                        .background(Color.appSlate100)
                        .clipShape(Circle())
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(DateUtils.displayDayName(store.selectedDate))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color.appSlate800)
                        if DateUtils.isToday(store.selectedDate) {
                            Text("Hôm nay")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color.appIndigo)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.appIndigo.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    Text(DateUtils.displayFullDate(store.selectedDate))
                        .font(.caption)
                        .foregroundColor(Color.appSlate400)
                }

                // Next day
                Button {
                    store.selectedDate = DateUtils.addDays(store.selectedDate, days: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.appSlate600)
                        .frame(width: 32, height: 32)
                        .background(Color.appSlate100)
                        .clipShape(Circle())
                }

                Spacer()

                // Copy from yesterday
                if !DateUtils.isToday(store.selectedDate) || transactions.isEmpty {
                    Button {
                        Task {
                            isCopying = true
                            try? await store.copyFromYesterday(to: store.selectedDate)
                            isCopying = false
                        }
                    } label: {
                        if isCopying {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Label("Sao chép", systemImage: "doc.on.doc")
                                .font(.system(size: 12, weight: .medium))
                        }
                    }
                    .foregroundColor(Color.appSlate600)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.appSlate100)
                    .clipShape(Capsule())
                    .disabled(isCopying)
                }
            }

            // Summary chips
            if !transactions.isEmpty {
                HStack(spacing: 12) {
                    if totalIncome > 0 {
                        SummaryChip(icon: "arrow.up", value: "+\(formatCompact(totalIncome))", color: .green)
                    }
                    if totalExpense > 0 {
                        SummaryChip(icon: "arrow.down", value: "-\(formatCompact(totalExpense))", color: .red)
                    }
                    if transactions.count > 0 {
                        Divider().frame(height: 14)
                        let netColor: Color = net < 0 ? .red : net > 0 ? .green : Color.appSlate400
                        Text(net == 0 ? "±0" : "\(net > 0 ? "+" : "")\(formatCompact(net))")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(netColor)
                        Text("· \(transactions.count) giao dịch")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
    }

    private var transactionsList: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(transactions) { txn in
                    TransactionRow(transaction: txn) {
                        editingTransaction = txn
                    } onDelete: {
                        deleteTarget = txn
                    }
                    .padding(.horizontal, 12)
                }
            }
            .padding(.vertical, 10)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 36))
                .foregroundColor(Color.appSlate400.opacity(0.5))
            Text("Chưa có giao dịch")
                .font(.subheadline)
                .foregroundColor(Color.appSlate400)
            Text("Kéo thẻ từ bên dưới hoặc nhấn + để thêm")
                .font(.caption)
                .foregroundColor(Color.appSlate400.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

private struct SummaryChip: View {
    let icon: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(value)
                .font(.system(size: 13, weight: .semibold))
        }
        .foregroundColor(color)
    }
}
