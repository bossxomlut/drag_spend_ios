import SwiftUI

struct CardPanelView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var showCreateCard = false
    @State private var justAddedIds: Set<UUID> = []
    @State private var cardFrames: [UUID: CGRect] = [:]
    @State private var gestureMode: GestureMode = .pending
    let isCompact: Bool
    let isCardDragEnabled: Bool
    let isMeasurementOnly: Bool
    let dropZoneFrame: CGRect
    @Binding var isQuickDragTargeted: Bool
    @Binding var ghostCard: SpendingCard?
    @Binding var ghostStartCenter: CGPoint
    @Binding var ghostAnchorOffset: CGSize
    @Binding var ghostTranslation: CGSize
    @Binding var isDraggingCard: Bool

    var addedCardIds: Set<UUID> {
        Set((store.transactionsByDate[store.selectedDate] ?? []).compactMap { $0.sourceCardId })
    }

    var expenseCards: [SpendingCard] {
        store.cards.filter {
            $0.type == .expense &&
            !addedCardIds.contains($0.id) &&
            (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search))
        }
    }

    var incomeCards: [SpendingCard] {
        store.cards.filter {
            $0.type == .income &&
            !addedCardIds.contains($0.id) &&
            (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        let cardDragGesture = DragGesture(minimumDistance: 0, coordinateSpace: .named("dayWithCardsSpace"))
            .onChanged { value in
                switch gestureMode {
                case .pending:
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) + 2, abs(dx) > 2 {
                        gestureMode = .scrolling
                        return
                    }
                    guard dy < -2, abs(dy) > abs(dx) + 1 else { return }
                    guard isCardDragEnabled else { return }
                    guard beginDrag(startLocation: value.startLocation) else { return }
                    gestureMode = .dragging
                    ghostTranslation = value.translation
                    let targeted = dropZoneFrame != .zero && dropZoneFrame.contains(value.location)
                    if targeted != isQuickDragTargeted { isQuickDragTargeted = targeted }
                case .scrolling:
                    return
                case .dragging:
                    ghostTranslation = value.translation
                    let targeted = dropZoneFrame != .zero && dropZoneFrame.contains(value.location)
                    if targeted != isQuickDragTargeted { isQuickDragTargeted = targeted }
                }
            }
            .onEnded { value in
                defer {
                    isQuickDragTargeted = false
                    gestureMode = .pending
                }
                guard gestureMode == .dragging else { return }
                let didDrop = dropZoneFrame.contains(value.location)
                if didDrop, let card = ghostCard {
                    quickAdd(card)
                }
                endDrag(didDrop: didDrop)
            }

        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                Text("Thẻ chi tiêu")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.appSlate700)

                Spacer()

                Button {
                    showCreateCard = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color.appIndigo)
                        .frame(width: 28, height: 28)
                        .background(Color.appIndigo.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, isCompact ? 6 : 8)

            if !isCompact {
                // Search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                        .foregroundColor(Color.appSlate400)
                    TextField("Tìm thẻ...", text: $search)
                        .font(.system(size: 13))
                        .autocorrectionDisabled()
                    if !search.isEmpty {
                        Button { search = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(Color.appSlate400)
                                .font(.caption)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.appSlate100)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 10)
                .padding(.bottom, 6)

                // Cards scroll
                if store.cards.isEmpty && !store.isLoadingCards {
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 14))
                            .foregroundColor(Color.appSlate400.opacity(0.6))
                        Text("Chưa có thẻ nào")
                            .font(.system(size: 13))
                            .foregroundColor(Color.appSlate400)
                        Button("Tạo thẻ") {
                            showCreateCard = true
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.appIndigo)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                } else if expenseCards.isEmpty && incomeCards.isEmpty && !store.isLoadingCards {
                    // All cards already added to this day
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.green.opacity(0.7))
                        Text(search.isEmpty ? "Đã thêm tất cả thẻ vào ngày này" : "Không tìm thấy thẻ")
                            .font(.system(size: 13))
                            .foregroundColor(Color.appSlate400)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                } else {
                    let cardsScrollView = ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 8) {
                            // Expense section
                            if !expenseCards.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("CHI TIÊU")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(Color.appSlate400)
                                        .tracking(0.8)
                                        .padding(.horizontal, 4)
                                    HStack(spacing: 6) {
                                        ForEach(expenseCards) { card in
                                            if isMeasurementOnly {
                                                SpendingCardRow(
                                                    card: card,
                                                    isJustAdded: justAddedIds.contains(card.id),
                                                    onQuickAdd: { quickAdd(card) }
                                                )
                                            } else {
                                                SpendingCardRow(
                                                    card: card,
                                                    isJustAdded: justAddedIds.contains(card.id),
                                                    onQuickAdd: { quickAdd(card) }
                                                )
                                                .background(
                                                    GeometryReader { proxy in
                                                        Color.clear.preference(
                                                            key: CardFramePreferenceKey.self,
                                                            value: [card.id: proxy.frame(in: .named("dayWithCardsSpace"))]
                                                        )
                                                    }
                                                )
                                            }
                                        }
                                    }
                                }
                            }

                            if !expenseCards.isEmpty && !incomeCards.isEmpty {
                                Divider()
                                    .frame(height: 70)
                                    .padding(.top, 16)
                            }

                            // Income section
                            if !incomeCards.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("THU NHẬP")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(Color.appSlate400)
                                        .tracking(0.8)
                                        .padding(.horizontal, 4)
                                    HStack(spacing: 6) {
                                        ForEach(incomeCards) { card in
                                            if isMeasurementOnly {
                                                SpendingCardRow(
                                                    card: card,
                                                    isJustAdded: justAddedIds.contains(card.id),
                                                    onQuickAdd: { quickAdd(card) }
                                                )
                                            } else {
                                                SpendingCardRow(
                                                    card: card,
                                                    isJustAdded: justAddedIds.contains(card.id),
                                                    onQuickAdd: { quickAdd(card) }
                                                )
                                                .background(
                                                    GeometryReader { proxy in
                                                        Color.clear.preference(
                                                            key: CardFramePreferenceKey.self,
                                                            value: [card.id: proxy.frame(in: .named("dayWithCardsSpace"))]
                                                        )
                                                    }
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 10)
                    }

                    if isMeasurementOnly {
                        cardsScrollView
                    } else {
                        cardsScrollView
                            .contentShape(Rectangle())
                            .scrollDisabled(isDraggingCard)
                            .simultaneousGesture(cardDragGesture)
                            .onPreferenceChange(CardFramePreferenceKey.self) { frames in
                                cardFrames = frames
                            }
                    }
                }
            }

        }
        .background(Color.appSurface)
        .sheet(isPresented: $showCreateCard) {
            CreateCardSheet()
        }
    }

    private func quickAdd(_ card: SpendingCard) {
        guard !justAddedIds.contains(card.id) else { return }
        let amount = card.defaultAmount
        justAddedIds.insert(card.id)
        Task {
            _ = try? await store.createTransaction(from: card, date: store.selectedDate, amount: amount)
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await MainActor.run { justAddedIds.remove(card.id) }
        }
    }

    private func cardId(at point: CGPoint) -> UUID? {
        for (id, frame) in cardFrames where frame.contains(point) {
            return id
        }
        return nil
    }

    private func beginDrag(startLocation: CGPoint) -> Bool {
        guard let cardId = cardId(at: startLocation),
              let frame = cardFrames[cardId],
              let card = store.cards.first(where: { $0.id == cardId })
        else { return false }
        ghostCard = card
        ghostStartCenter = CGPoint(x: frame.midX, y: frame.midY)
        ghostAnchorOffset = CGSize(width: startLocation.x - frame.midX, height: startLocation.y - frame.midY)
        ghostTranslation = .zero
        isDraggingCard = true
        return true
    }

    private func endDrag(didDrop: Bool) {
        isDraggingCard = false
        let animation: Animation = didDrop
            ? .easeOut(duration: 0.12)
            : .spring(response: 0.35, dampingFraction: 0.78)
        withAnimation(animation) {
            ghostTranslation = .zero
        }
        let delay: Double = didDrop ? 0.12 : 0.25
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            ghostCard = nil
        }
    }
}

private struct CardFramePreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

private enum GestureMode {
    case pending
    case scrolling
    case dragging
}
