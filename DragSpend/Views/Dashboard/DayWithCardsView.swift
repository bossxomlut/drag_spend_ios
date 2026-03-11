import SwiftUI

/// Main "Day" tab layout — shows the selected day's transactions (top, droppable)
/// and the spending card panel (bottom, draggable). Drag a card up to add it.
struct DayWithCardsView: View {
    @EnvironmentObject var store: AppStore
    @State private var isDropTargeted = false
    @State private var cardPanelHeight: CGFloat = 220

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                // ── Top: Selected Day (drop zone) ─────────────────
                SelectedDayView(isDropTargeted: $isDropTargeted)
                    .frame(height: geo.size.height - cardPanelHeight)
                    .dropDestination(for: SpendingCard.self) { cards, _ in
                        guard let card = cards.first else { return false }
                        Task { await addCard(card, to: store.selectedDate) }
                        return true
                    } isTargeted: { targeted in
                        withAnimation(.easeInOut(duration: 0.15)) {
                            isDropTargeted = targeted
                        }
                    }

                Divider()

                // ── Bottom: Card Panel (draggable cards) ───────────
                CardPanelView()
                    .frame(height: cardPanelHeight)
            }
        }
    }

    private func addCard(_ card: SpendingCard, to date: String) async {
        let amount = card.defaultAmount
        do {
            _ = try await store.createTransaction(from: card, date: date, amount: amount)
        } catch {
            // Silently fail — user will see no transaction
        }
    }
}
