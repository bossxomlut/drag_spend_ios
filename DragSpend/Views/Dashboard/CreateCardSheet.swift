import SwiftUI

struct CreateCardSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var editCard: SpendingCard? = nil

    @State private var title = ""
    @State private var type: TransactionType = .expense
    @State private var categoryId: UUID? = nil
    @State private var note = ""
    @State private var variants: [VariantInput] = [VariantInput(isDefault: true)]
    @State private var isSaving = false
    @State private var errorMessage: String?

    var isEditing: Bool { editCard != nil }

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
                    FormSection(label: "Tên thẻ *") {
                        TextField("VD: Ăn sáng, Cà phê, Lương...", text: $title)
                            .styledInput()
                    }

                    // Category
                    FormSection(label: "Danh mục") {
                        CategoryPicker(categories: filteredCategories, selectedId: $categoryId)
                    }

                    // Variants
                    FormSection(label: "Số tiền (mức giá)") {
                        VStack(spacing: 8) {
                            ForEach(Array(variants.enumerated()), id: \.element.id) { idx, variant in
                                VariantRow(
                                    variant: $variants[idx],
                                    isDefault: variant.isDefault,
                                    canRemove: variants.count > 1,
                                    onSetDefault: { setDefault(idx: idx) },
                                    onRemove: { removeVariant(idx: idx) }
                                )
                            }
                            Button {
                                variants.append(VariantInput())
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus.circle")
                                        .font(.system(size: 13))
                                    Text("Thêm mức giá")
                                        .font(.system(size: 13, weight: .medium))
                                }
                                .foregroundColor(Color.appIndigo)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.appIndigo.opacity(0.4), lineWidth: 1)
                                )
                            }
                        }
                        Text("25k = 25,000đ · 1.5tr = 1,500,000đ")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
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
            .navigationTitle(isEditing ? "Chỉnh sửa thẻ" : "Tạo thẻ mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(Color.appSlate600)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isSaving ? "Đang lưu..." : (isEditing ? "Cập nhật" : "Tạo thẻ")) {
                        Task { await save() }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color.appIndigo)
                    .disabled(isSaving || title.isEmpty || variants.allSatisfy { $0.amount.isEmpty })
                }
            }
            .onAppear { populateIfEditing() }
        }
    }

    // MARK: - Actions

    private func setDefault(idx: Int) {
        for i in variants.indices { variants[i].isDefault = (i == idx) }
    }

    private func removeVariant(idx: Int) {
        let wasDefault = variants[idx].isDefault
        variants.remove(at: idx)
        if wasDefault && !variants.isEmpty {
            variants[0].isDefault = true
        }
    }

    private func populateIfEditing() {
        guard let card = editCard else { return }
        title = card.title
        type = card.type
        categoryId = card.categoryId
        note = card.note ?? ""
        if let v = card.variants, !v.isEmpty {
            variants = v.sorted(by: { $0.position < $1.position }).map {
                VariantInput(label: $0.label ?? "", amount: formatCompact($0.amount), isDefault: $0.isDefault)
            }
        }
    }

    private func save() async {
        guard !title.isEmpty else { return }
        isSaving = true
        errorMessage = nil
        do {
            if let card = editCard {
                try await store.updateCard(
                    id: card.id, title: title, type: type,
                    categoryId: categoryId, note: note.isEmpty ? nil : note,
                    variants: variants
                )
            } else {
                try await store.createCard(
                    title: title, type: type,
                    categoryId: categoryId, note: note.isEmpty ? nil : note,
                    variants: variants
                )
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}

// MARK: - Variant row

private struct VariantRow: View {
    @Binding var variant: VariantInput
    let isDefault: Bool
    let canRemove: Bool
    let onSetDefault: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            // Default badge
            Button(action: onSetDefault) {
                Image(systemName: isDefault ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundColor(isDefault ? Color.appIndigo : Color.appSlate400)
            }

            // Label
            TextField("Tên mức (tuỳ chọn)", text: $variant.label)
                .font(.system(size: 13))
                .frame(maxWidth: 100)
                .styledInput()

            // Amount
            TextField("Số tiền *", text: $variant.amount)
                .keyboardType(.numbersAndPunctuation)
                .font(.system(size: 13))
                .frame(maxWidth: .infinity)
                .styledInput()

            // Remove
            if canRemove {
                Button(action: onRemove) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundColor(.red.opacity(0.7))
                        .font(.system(size: 18))
                }
            }
        }
    }
}

// MARK: - Shared sub-components used by both sheets

struct TypeToggle: View {
    @Binding var selected: TransactionType
    var onChange: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            typeButton(.expense)
            typeButton(.income)
        }
    }

    @ViewBuilder
    private func typeButton(_ t: TransactionType) -> some View {
        Button {
            selected = t
            onChange?()
        } label: {
            Text(t.label)
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(selected == t ? (t == .expense ? Color.red : Color.green) : Color.white)
                .foregroundColor(selected == t ? .white : Color.appSlate500)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(selected == t ? Color.clear : Color.appSlate200, lineWidth: 1)
                )
        }
    }
}

struct CategoryPicker: View {
    let categories: [Category]
    @Binding var selectedId: UUID?

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(categories) { cat in
                Button {
                    selectedId = (selectedId == cat.id) ? nil : cat.id
                } label: {
                    HStack(spacing: 4) {
                        Text(cat.icon)
                            .font(.system(size: 13))
                        Text(cat.name)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(selectedId == cat.id ? Color(hex: cat.color) : Color.appSlate100)
                    .foregroundColor(selectedId == cat.id ? .white : Color.appSlate700)
                    .clipShape(Capsule())
                }
            }
        }
    }
}

struct FormSection<Content: View>: View {
    let label: LocalizedStringKey
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.appSlate700)
            content()
        }
    }
}

// MARK: - FlowLayout for category chips

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.last.map { $0.maxY } ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: ProposedViewSize(width: bounds.width, height: nil), subviews: subviews)
        for row in rows {
            for (view, frame) in zip(row.views, row.frames) {
                view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
            }
        }
    }

    private struct Row {
        var views: [LayoutSubview] = []
        var frames: [CGRect] = []
        var maxY: CGFloat = 0
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        let width = proposal.width ?? 320
        var rows: [Row] = [Row()]
        var x: CGFloat = 0
        var y: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x + size.width > width && !rows[rows.count - 1].views.isEmpty {
                y = rows[rows.count - 1].maxY + spacing
                x = 0
                rows.append(Row())
            }
            let frame = CGRect(x: x, y: y, width: size.width, height: size.height)
            rows[rows.count - 1].views.append(view)
            rows[rows.count - 1].frames.append(frame)
            rows[rows.count - 1].maxY = max(rows[rows.count - 1].maxY, frame.maxY)
            x += size.width + spacing
        }
        return rows
    }
}

// MARK: - Input modifier

extension View {
    func styledInput() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.appSlate200, lineWidth: 1)
            )
    }
}

// Workaround for missing appSlate500
extension Color {
    static let appSlate500 = Color(hex: "#64748b")
}
