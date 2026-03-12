import SwiftUI

struct CardPanelView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var showCreateCard = false
    let isCompact: Bool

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
                    ScrollView(.horizontal, showsIndicators: false) {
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
                                            SpendingCardRow(card: card)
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
                                            SpendingCardRow(card: card)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 10)
                    }
                }
            }

        }
        .background(Color.appSurface)
        .sheet(isPresented: $showCreateCard) {
            CreateCardSheet()
        }
    }
}
