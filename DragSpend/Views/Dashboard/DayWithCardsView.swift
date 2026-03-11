import SwiftUI

/// Main "Day" tab layout — shows the selected day's transactions (top)
/// and the spending card panel (bottom). Tap (+) on a card to add it.
struct DayWithCardsView: View {
    @EnvironmentObject var store: AppStore

    private var addedCardIds: Set<UUID> {
        Set((store.transactionsByDate[store.selectedDate] ?? []).compactMap { $0.sourceCardId })
    }

    private var hasVisibleCards: Bool {
        store.cards.contains { !addedCardIds.contains($0.id) }
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                // ── Top: Selected Day ─────────────────────────────
                // When cards are visible give the panel a fixed slice; otherwise
                // the panel sizes itself to fit its compact content.
                if hasVisibleCards {
                    SelectedDayView()
                        .frame(height: geo.size.height - 230)

                    Divider()

                    CardPanelView()
                        .frame(height: 230)
                } else {
                    SelectedDayView()
                        .frame(maxHeight: .infinity)

                    Divider()

                    CardPanelView()
                }
            }
            .animation(.easeInOut(duration: 0.2), value: hasVisibleCards)
        }
    }
}
