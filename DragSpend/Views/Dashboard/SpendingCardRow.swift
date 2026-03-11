import SwiftUI

struct SpendingCardRow: View {
    @EnvironmentObject var store: AppStore
    let card: SpendingCard
    @State private var editOpen = false
    @State private var deleteAlert = false
    @State private var justAdded = false
    @State private var isDragging = false

    private var isExpense: Bool { card.type == .expense }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Icon + title
            HStack(spacing: 6) {
                Text(card.category?.icon ?? "📦")
                    .font(.system(size: 18))
                Text(card.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.appSlate700)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Variants / amount chips
            if let variants = card.variants, variants.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(variants.sorted(by: { $0.position < $1.position })) { v in
                            Button {
                                Task { try? await store.setDefaultVariant(cardId: card.id, variantId: v.id) }
                            } label: {
                                Text(v.label.map { "\($0) \(formatCompact(v.amount))" } ?? formatCompact(v.amount))
                                    .font(.system(size: 10, weight: .medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(v.isDefault ? (isExpense ? Color.red.opacity(0.15) : Color.green.opacity(0.15)) : Color.appSlate100)
                                    .foregroundColor(v.isDefault ? (isExpense ? .red : .green) : Color.appSlate600)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(
                                            v.isDefault ? (isExpense ? Color.red.opacity(0.4) : Color.green.opacity(0.4)) : Color.clear,
                                            lineWidth: 1
                                        )
                                    )
                            }
                        }
                    }
                }
            } else {
                Text(formatCompact(card.defaultAmount))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(isExpense ? .red : .green)
            }

            // Quick-add button
            Button {
                quickAdd()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: justAdded ? "checkmark" : "plus")
                        .font(.system(size: 11, weight: .bold))
                    Text(justAdded ? "Đã thêm" : "+ vào ngày này")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(justAdded ? .green : Color.appIndigo)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background((justAdded ? Color.green : Color.appIndigo).opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(10)
        .frame(width: 130)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isExpense ? Color(hex: "#fecaca") : Color(hex: "#bbf7d0"),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(isDragging ? 0.15 : 0.04), radius: isDragging ? 8 : 3, x: 0, y: isDragging ? 4 : 1)
        .scaleEffect(isDragging ? 1.05 : 1.0)
        .draggable(card) {
            // Preview shown while dragging
            cardDragPreview
        }
        .contextMenu {
            Button {
                editOpen = true
            } label: {
                Label("Chỉnh sửa thẻ", systemImage: "pencil")
            }
            Button(role: .destructive) {
                deleteAlert = true
            } label: {
                Label("Xóa thẻ", systemImage: "trash")
            }
        }
        .sheet(isPresented: $editOpen) {
            CreateCardSheet(editCard: card)
        }
        .alert("Xóa thẻ", isPresented: $deleteAlert) {
            Button("Xóa", role: .destructive) {
                Task { try? await store.deleteCard(id: card.id) }
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Thẻ \"\(card.title)\" sẽ bị xóa vĩnh viễn.")
        }
    }

    private var cardDragPreview: some View {
        VStack(spacing: 4) {
            Text(card.category?.icon ?? "📦")
                .font(.title2)
            Text(card.title)
                .font(.caption.weight(.semibold))
                .foregroundColor(Color.appSlate700)
            Text(formatCompact(card.defaultAmount))
                .font(.caption.weight(.bold))
                .foregroundColor(isExpense ? .red : .green)
        }
        .padding(10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
    }

    private func quickAdd() {
        guard !justAdded else { return }
        let amount = card.defaultAmount
        justAdded = true
        Task {
            _ = try? await store.createTransaction(from: card, date: store.selectedDate, amount: amount)
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await MainActor.run { justAdded = false }
        }
    }
}
