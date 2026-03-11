import SwiftUI

struct TransactionRow: View {
    let transaction: Transaction
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            // Category icon badge
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 36, height: 36)
                Text(transaction.category?.icon ?? "📦")
                    .font(.system(size: 16))
            }

            // Title + category
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.appSlate700)
                    .lineLimit(1)
                if let catName = transaction.category?.name {
                    Text(catName)
                        .font(.caption)
                        .foregroundColor(Color.appSlate400)
                }
                if let note = transaction.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundColor(Color.appSlate400)
                        .lineLimit(1)
                        .italic()
                }
            }

            Spacer()

            // Amount
            Text("\(transaction.type == .expense ? "-" : "+")\(formatCompact(transaction.amount))")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(transaction.type == .expense ? Color.appRed : Color.appGreen)

            // Actions
            HStack(spacing: 4) {
                Button { onEdit() } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.appSlate400)
                        .frame(width: 28, height: 28)
                        .background(Color.appSlate100)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                Button { onDelete() } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.red.opacity(0.6))
                        .frame(width: 28, height: 28)
                        .background(Color.red.opacity(0.07))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
    }

    private var categoryColor: Color {
        Color(hex: transaction.category?.color ?? "#6366f1")
    }
}
