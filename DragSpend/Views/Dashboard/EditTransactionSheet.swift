import SwiftUI

struct EditTransactionSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let transaction: Transaction

    @State private var title: String
    @State private var amount: String
    @State private var type: TransactionType
    @State private var categoryId: UUID?
    @State private var note: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(transaction: Transaction) {
        self.transaction = transaction
        _title = State(initialValue: transaction.title)
        _amount = State(initialValue: transaction.amount == 0 ? "" : formatCompact(transaction.amount))
        _type = State(initialValue: transaction.type)
        _categoryId = State(initialValue: transaction.categoryId)
        _note = State(initialValue: transaction.note ?? "")
    }

    var filteredCategories: [Category] {
        store.categories.filter { $0.type == type }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Type toggle
                    TypeToggle(selected: $type, onChange: { categoryId = nil })

                    // Title
                    FormSection(label: "Tên giao dịch *") {
                        TextField("VD: Ăn sáng, Cà phê...", text: $title)
                            .styledInput()
                    }

                    // Amount
                    FormSection(label: "Số tiền *") {
                        TextField("VD: 35k, 1.5tr", text: $amount)
                            .keyboardType(.numbersAndPunctuation)
                            .styledInput()
                        Text("25k = 25,000đ · 1.5tr = 1,500,000đ")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
                    }

                    // Category
                    FormSection(label: "Danh mục") {
                        CategoryPicker(categories: filteredCategories, selectedId: $categoryId)
                    }

                    // Note
                    FormSection(label: "Ghi chú") {
                        TextField("Ghi chú thêm...", text: $note)
                            .styledInput()
                    }

                    if let error = errorMessage {
                        Text(error).font(.caption).foregroundColor(.red)
                    }
                }
                .padding(20)
            }
            .background(Color.appSlate50.ignoresSafeArea())
            .navigationTitle("Chỉnh sửa giao dịch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(Color.appSlate600)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isSaving ? "Đang lưu..." : "Lưu") {
                        Task { await save() }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color.appIndigo)
                    .disabled(isSaving || title.isEmpty || amount.isEmpty)
                }
            }
        }
    }

    private func save() async {
        guard !title.isEmpty, !amount.isEmpty else { return }
        isSaving = true
        errorMessage = nil
        do {
            try await store.updateTransaction(
                id: transaction.id,
                date: transaction.date,
                title: title.trimmingCharacters(in: .whitespaces),
                amount: parseCompact(amount),
                type: type,
                categoryId: categoryId,
                note: note.isEmpty ? nil : note
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}
