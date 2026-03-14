import SwiftUI

struct SpendingCardRow: View {
    @EnvironmentObject var store: AppStore
    let card: SpendingCard
    let isJustAdded: Bool
    let onQuickAdd: () -> Void
    @State private var editOpen = false
    @State private var deleteAlert = false

    private var isExpense: Bool { card.type == .expense }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Icon + title + actions
            HStack(alignment: .top, spacing: 4) {
                Text(card.category?.icon ?? "📦")
                    .font(.system(size: 16))
                Text(card.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.appSlate700)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
                Menu {
                    Button { editOpen = true } label: {
                        Label("Chỉnh sửa thẻ", systemImage: "pencil")
                    }
                    Button(role: .destructive) { deleteAlert = true } label: {
                        Label("Xóa thẻ", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color.appSlate400)
                        .frame(width: 22, height: 22)
                        .background(Color.appSlate100)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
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
                onQuickAdd()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isJustAdded ? "checkmark" : "plus")
                        .font(.system(size: 11, weight: .bold))
                    Text(isJustAdded ? "Đã thêm" : "Thêm")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(isJustAdded ? .green : Color.appIndigo)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background((isJustAdded ? Color.green : Color.appIndigo).opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(10)
        .frame(width: 130)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isExpense ? Color(hex: "#fecaca") : Color(hex: "#bbf7d0"),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
        .sheet(isPresented: $editOpen) {
            CreateCardSheet(editCard: card)
        }
        .alert("Xóa thẻ", isPresented: $deleteAlert) {
            Button("Xóa", role: .destructive) {
                Task { try? await store.deleteCard(id: card.id) }
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text(String(format: NSLocalizedString("Thẻ \"%@\" sẽ bị xóa vĩnh viễn.", comment: ""), card.title))
        }
    }

}

struct SpendingCardGhostView: View {
    let card: SpendingCard

    private var isExpense: Bool { card.type == .expense }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                Text(card.category?.icon ?? "📦")
                    .font(.system(size: 16))
                Text(card.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.appSlate700)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let variants = card.variants, variants.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(variants.sorted(by: { $0.position < $1.position })) { v in
                            Text(v.label.map { "\($0) \(formatCompact(v.amount))" } ?? formatCompact(v.amount))
                                .font(.system(size: 10, weight: .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(v.isDefault ? (isExpense ? Color.red.opacity(0.15) : Color.green.opacity(0.15)) : Color.appSlate100)
                                .foregroundColor(v.isDefault ? (isExpense ? .red : .green) : Color.appSlate600)
                                .clipShape(Capsule())
                        }
                    }
                }
            } else {
                Text(formatCompact(card.defaultAmount))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(isExpense ? .red : .green)
            }
        }
        .padding(10)
        .frame(width: 130)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isExpense ? Color(hex: "#fecaca") : Color(hex: "#bbf7d0"),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
    }
}
