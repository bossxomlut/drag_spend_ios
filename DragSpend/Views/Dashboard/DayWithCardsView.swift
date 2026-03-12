import SwiftUI

// MARK: - Top-corners-only rounded shape
private struct TopRounded: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        ).cgPath)
    }
}

/// Main "Day" tab layout — SelectedDayView filling the full height,
/// with a draggable bottom-sheet style CardPanel overlaid on top (like
/// Flutter's DraggableScrollableSheet).
struct DayWithCardsView: View {
    @EnvironmentObject var store: AppStore

    @State private var cardPanelHeight: CGFloat = 52
    @State private var dragStartHeight: CGFloat = 52
    @State private var isDragging = false
    @State private var measuredCardPanelHeight: CGFloat = 52
    @State private var contentHeight: CGFloat = 0
    @State private var autoExpandTask: Task<Void, Never>? = nil
    @State private var dropZoneFrame: CGRect = .zero
    @State private var isQuickDragTargeted = false
    @State private var ghostCard: SpendingCard? = nil
    @State private var ghostStartCenter: CGPoint = .zero
    @State private var ghostAnchorOffset: CGSize = .zero
    @State private var ghostTranslation: CGSize = .zero
    @State private var isDraggingCard = false

    private let handleBarHeight: CGFloat = 28
    private let collapsedHeight: CGFloat = 52
    private let snapStops: [CGFloat] = [52, 230, 370]
    private let cardDragEnabledHeight: CGFloat = 60
    private let coordinateSpaceName = "dayWithCardsSpace"

    var body: some View {
        GeometryReader { geo in
            let hardMaxH = min(geo.size.height * 0.75, snapStops.last ?? 370)
            let expandedStop = max(collapsedHeight, min(contentHeight > 0 ? contentHeight : hardMaxH, hardMaxH))
            let midStop = min(snapStops.count > 1 ? snapStops[1] : collapsedHeight, expandedStop)
            let dynamicStops = uniqueStops([collapsedHeight, midStop, expandedStop])
            let sheetHeight = measuredCardPanelHeight + handleBarHeight
            let isCompact = cardPanelHeight <= collapsedHeight + 8
            let isCardDragEnabled = cardPanelHeight > cardDragEnabledHeight
            let baseDropZoneFrame: CGRect = dropZoneFrame == .zero
                ? CGRect(origin: .zero, size: geo.size)
                : dropZoneFrame
            let activeDropZoneFrame: CGRect = CGRect(
                x: baseDropZoneFrame.minX,
                y: baseDropZoneFrame.minY,
                width: baseDropZoneFrame.width,
                height: max(0, baseDropZoneFrame.height - sheetHeight)
            )

            ZStack(alignment: .bottom) {
                // ── Full-screen transaction view ───────────────────
                SelectedDayView(bottomPadding: sheetHeight, externalDragTargeted: isQuickDragTargeted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .preference(key: DropZoneFrameKey.self, value: proxy.frame(in: .named(coordinateSpaceName)))
                        }
                    )

                // ── Bottom sheet (card panel) ──────────────────────
                VStack(spacing: 0) {
                    dragHandle(minH: collapsedHeight, maxH: expandedStop, stops: dynamicStops)

                    CardPanelView(
                        isCompact: isCompact,
                        isCardDragEnabled: isCardDragEnabled,
                        isMeasurementOnly: false,
                        dropZoneFrame: activeDropZoneFrame,
                        isQuickDragTargeted: $isQuickDragTargeted,
                        ghostCard: $ghostCard,
                        ghostStartCenter: $ghostStartCenter,
                        ghostAnchorOffset: $ghostAnchorOffset,
                        ghostTranslation: $ghostTranslation,
                        isDraggingCard: $isDraggingCard
                    )
                        .frame(minHeight: collapsedHeight, maxHeight: cardPanelHeight, alignment: .top)
                        .background(
                            GeometryReader { proxy in
                                Color.clear
                                    .preference(key: CardPanelHeightKey.self, value: proxy.size.height)
                            }
                        )
                }
                .frame(maxWidth: .infinity)
                // clip content to rounded top corners
                .clipShape(TopRounded(radius: 16))
                .background(
                    TopRounded(radius: 16)
                        .fill(Color.appSurface)
                        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: -3)
                )

                if let ghostCard {
                    let ghostPosition = CGPoint(
                        x: ghostStartCenter.x + ghostTranslation.width + ghostAnchorOffset.width,
                        y: ghostStartCenter.y + ghostTranslation.height + ghostAnchorOffset.height
                    )
                    SpendingCardGhostView(card: ghostCard)
                        .frame(width: 130)
                        .position(ghostPosition)
                        .opacity(0.98)
                        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
                        .allowsHitTesting(false)
                        .zIndex(10)
                }
            }
            .coordinateSpace(name: coordinateSpaceName)
            .onPreferenceChange(CardPanelHeightKey.self) { height in
                guard height > 0 else { return }
                measuredCardPanelHeight = height
            }
            .overlay(
                CardPanelView(
                    isCompact: false,
                    isCardDragEnabled: isCardDragEnabled,
                    isMeasurementOnly: true,
                    dropZoneFrame: activeDropZoneFrame,
                    isQuickDragTargeted: $isQuickDragTargeted,
                    ghostCard: $ghostCard,
                    ghostStartCenter: $ghostStartCenter,
                    ghostAnchorOffset: $ghostAnchorOffset,
                    ghostTranslation: $ghostTranslation,
                    isDraggingCard: $isDraggingCard
                )
                    .fixedSize(horizontal: false, vertical: true)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .preference(key: CardPanelContentHeightKey.self, value: proxy.size.height)
                        }
                    )
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            )
            .onPreferenceChange(CardPanelContentHeightKey.self) { height in
                guard height > 0 else { return }
                contentHeight = height
            }
            .onPreferenceChange(DropZoneFrameKey.self) { frame in
                guard frame != .zero else { return }
                dropZoneFrame = frame
            }
            .onAppear {
                clampHeight(maxH: expandedStop)
            }
            .onChange(of: geo.size.height) { _ in
                clampHeight(maxH: expandedStop)
            }
            .onChange(of: contentHeight) { _ in
                clampHeight(maxH: expandedStop)
            }
            .onChange(of: store.selectedDate) { _ in
                scheduleAutoExpand(midStop: midStop)
            }
            .onChange(of: store.transactionsByDate) { _ in
                // Re-evaluate after transactions are loaded for the new date
                scheduleAutoExpand(midStop: midStop)
            }
        }
    }

    // MARK: - Drag Handle

    @ViewBuilder
    private func dragHandle(minH: CGFloat, maxH: CGFloat, stops: [CGFloat]) -> some View {
        ZStack {
            Capsule()
                .fill(Color.appSlate400.opacity(0.45))
                .frame(width: 40, height: 4)
        }
        .frame(maxWidth: .infinity)
        .frame(height: handleBarHeight)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 4, coordinateSpace: .global)
                .onChanged { value in
                    // Capture start height once per gesture (even mid-animation)
                    if !isDragging {
                        isDragging = true
                        dragStartHeight = cardPanelHeight
                    }
                    let proposed = dragStartHeight - value.translation.height
                    cardPanelHeight = min(max(proposed, minH), maxH)
                }
                .onEnded { _ in
                    isDragging = false
                    let nearest = stops
                        .filter { $0 >= minH && $0 <= maxH }
                        .min(by: { abs($0 - cardPanelHeight) < abs($1 - cardPanelHeight) })
                        ?? cardPanelHeight
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        cardPanelHeight = nearest
                    }
                    dragStartHeight = nearest
                }
        )
        .onTapGesture {
            let availableStops = stops.filter { $0 >= collapsedHeight && $0 <= maxH }
            guard !availableStops.isEmpty else { return }
            guard let idx = availableStops.firstIndex(where: { abs($0 - cardPanelHeight) < 20 }) else { return }
            let next = availableStops[(idx + 1) % availableStops.count]
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                cardPanelHeight = next
            }
            dragStartHeight = next
        }
    }

    private func scheduleAutoExpand(midStop: CGFloat) {
        autoExpandTask?.cancel()
        autoExpandTask = Task {
            try? await Task.sleep(nanoseconds: 400_000_000) // 0.4s debounce
            guard !Task.isCancelled else { return }
            let hasTransactions = !(store.transactionsByDate[store.selectedDate] ?? []).isEmpty
            // Only expand when there are no transactions — never auto-collapse
            guard !hasTransactions else { return }
            await MainActor.run {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                    cardPanelHeight = midStop
                }
                dragStartHeight = midStop
            }
        }
    }

    private func clampHeight(maxH: CGFloat) {
        let clamped = min(max(cardPanelHeight, collapsedHeight), maxH)
        if clamped != cardPanelHeight {
            cardPanelHeight = clamped
        }
        dragStartHeight = cardPanelHeight
    }

    private func uniqueStops(_ stops: [CGFloat]) -> [CGFloat] {
        var result: [CGFloat] = []
        for s in stops {
            if !result.contains(where: { abs($0 - s) < 0.5 }) {
                result.append(s)
            }
        }
        return result
    }
}

private struct CardPanelHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct CardPanelContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct DropZoneFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}
