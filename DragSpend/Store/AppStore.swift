import Foundation
import Combine
import Supabase

@MainActor
final class AppStore: ObservableObject {
    static let shared = AppStore()
    private init() {}

    // MARK: - Auth
    @Published var isAuthenticated: Bool = false
    @Published var userId: UUID? = nil
    @Published var isCheckingAuth: Bool = true

    // MARK: - Selected date / view month
    @Published var selectedDate: String = DateUtils.todayString()
    @Published var viewMonth: String = DateUtils.currentMonthString()

    // MARK: - Data
    @Published var categories: [Category] = []
    @Published var cards: [SpendingCard] = []
    @Published var transactionsByDate: [String: [Transaction]] = [:]

    // MARK: - Loading states
    @Published var isLoadingCards: Bool = false
    @Published var isLoadingTransactions: Bool = false

    // MARK: - Error
    @Published var errorMessage: String? = nil

    // MARK: - Auth listener
    func startAuthListener() {
        Task {
            for await (event, session) in supabase.auth.authStateChanges {
                self.isAuthenticated = session != nil
                self.userId = session.flatMap { UUID(uuidString: $0.user.id.uuidString) }
                // First event is always initialSession — auth state is now known
                if isCheckingAuth { isCheckingAuth = false }
                if event == .signedIn || event == .initialSession, session != nil {
                    await ensureProfile()
                    await loadCategories()
                    await loadCards()
                }
                if event == .signedOut {
                    self.categories = []
                    self.cards = []
                    self.transactionsByDate = [:]
                }
            }
        }
    }

    // MARK: - Profile
    func ensureProfile() async {
        guard let user = try? await supabase.auth.user() else { return }
        let uid = user.id
        guard let uuid = UUID(uuidString: uid.uuidString) else { return }

        _ = try? await supabase
            .from("profiles")
            .upsert(["id": uid.uuidString, "name": user.userMetadata["name"]?.stringValue ?? ""],
                    onConflict: "id")
            .execute()

        // Seed categories if none
        let catCount = (try? await supabase
            .from("categories")
            .select("id", head: true, count: .exact)
            .execute().count) ?? 0

        if catCount == 0 {
            _ = try? await supabase.rpc("seed_default_categories", params: ["p_user_id": uuid]).execute()
            await loadCategories()
        }

        // Seed default cards if none
        let cardCount = (try? await supabase
            .from("spending_cards")
            .select("id", head: true, count: .exact)
            .execute().count) ?? 0

        if cardCount == 0 {
            _ = try? await supabase.rpc("seed_default_cards", params: ["p_user_id": uuid]).execute()
            await loadCards()
        }
    }

    // MARK: - Categories
    func loadCategories() async {
        do {
            let data: [Category] = try await supabase
                .from("categories")
                .select()
                .order("type")
                .order("name")
                .execute()
                .value
            self.categories = data
        } catch {
            print("❌ loadCategories error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }

    // MARK: - Cards
    func loadCards() async {
        isLoadingCards = true
        defer { isLoadingCards = false }
        do {
            let data: [SpendingCard] = try await supabase
                .from("spending_cards")
                .select("*, category:categories(*), variants:card_variants(*)")
                .order("use_count", ascending: false)
                .order("position")
                .execute()
                .value
            self.cards = data
        } catch {
            print("❌ loadCards error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }

    func createCard(title: String, type: TransactionType, categoryId: UUID?, note: String?, variants: [VariantInput]) async throws {
        guard let uid = userId else { throw AppError.notAuthenticated }

        let card: SpendingCard = try await supabase
            .from("spending_cards")
            .insert(InsertCardPayload(userId: uid, title: title, categoryId: categoryId, type: type, note: note.flatMap { $0.isEmpty ? nil : $0 }))
            .select()
            .single()
            .execute()
            .value

        let filteredVariants = variants.filter { !$0.amount.isEmpty }
        if !filteredVariants.isEmpty {
            let variantPayloads = filteredVariants.enumerated().map { idx, v in
                InsertVariantPayload(
                    cardId: card.id,
                    label: v.label.isEmpty ? nil : v.label,
                    amount: parseCompact(v.amount),
                    isDefault: v.isDefault,
                    position: idx
                )
            }
            try await supabase.from("card_variants").insert(variantPayloads).execute()
        }

        let full: SpendingCard = try await supabase
            .from("spending_cards")
            .select("*, category:categories(*), variants:card_variants(*)")
            .eq("id", value: card.id)
            .single()
            .execute()
            .value

        cards.insert(full, at: 0)
    }

    func updateCard(id: UUID, title: String, type: TransactionType, categoryId: UUID?, note: String?, variants: [VariantInput]) async throws {
        struct UpdateCardBody: Encodable {
            let title: String
            let type: TransactionType
            let categoryId: UUID?
            let note: String?
            let updatedAt: String
        }
        let body = UpdateCardBody(
            title: title,
            type: type,
            categoryId: categoryId,
            note: note.flatMap { $0.isEmpty ? nil : $0 },
            updatedAt: ISO8601DateFormatter().string(from: Date())
        )
        try await supabase
            .from("spending_cards")
            .update(body)
            .eq("id", value: id)
            .execute()

        // Replace variants
        try await supabase.from("card_variants").delete().eq("card_id", value: id).execute()
        let filtered = variants.filter { !$0.amount.isEmpty }
        if !filtered.isEmpty {
            let payloads = filtered.enumerated().map { idx, v in
                InsertVariantPayload(
                    cardId: id,
                    label: v.label.isEmpty ? nil : v.label,
                    amount: parseCompact(v.amount),
                    isDefault: v.isDefault,
                    position: idx
                )
            }
            try await supabase.from("card_variants").insert(payloads).execute()
        }

        let full: SpendingCard = try await supabase
            .from("spending_cards")
            .select("*, category:categories(*), variants:card_variants(*)")
            .eq("id", value: id)
            .single()
            .execute()
            .value

        if let idx = cards.firstIndex(where: { $0.id == id }) {
            cards[idx] = full
        }
    }

    func deleteCard(id: UUID) async throws {
        try await supabase.from("spending_cards").delete().eq("id", value: id).execute()
        cards.removeAll { $0.id == id }
    }

    func setDefaultVariant(cardId: UUID, variantId: UUID) async throws {
        // Clear all defaults for this card
        struct ClearDefault: Encodable { let isDefault: Bool }
        try await supabase
            .from("card_variants")
            .update(ClearDefault(isDefault: false))
            .eq("card_id", value: cardId)
            .execute()
        // Set new default
        struct SetDefault: Encodable { let isDefault: Bool }
        try await supabase
            .from("card_variants")
            .update(SetDefault(isDefault: true))
            .eq("id", value: variantId)
            .execute()
        // Reload
        await loadCards()
    }

    // MARK: - Transactions
    func loadTransactions(for date: String) async {
        isLoadingTransactions = true
        defer { isLoadingTransactions = false }
        do {
            let data: [Transaction] = try await supabase
                .from("transactions")
                .select("*, category:categories(*)")
                .eq("date", value: date)
                .order("position")
                .execute()
                .value
            transactionsByDate[date] = data
        } catch {
            print("❌ loadTransactions(\(date)) error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }

    func loadMonthlyTransactions(for yearMonth: String) async {
        let start = "\(yearMonth)-01"
        // End of month
        guard let firstDay = DateUtils.dateFrom(string: start) else { return }
        let endDay = DateUtils.endOfMonth(firstDay)
        let end = DateUtils.string(from: endDay)

        do {
            let data: [Transaction] = try await supabase
                .from("transactions")
                .select("*, category:categories(*)")
                .gte("date", value: start)
                .lte("date", value: end)
                .order("date")
                .order("position")
                .execute()
                .value

            // Group by date
            var grouped: [String: [Transaction]] = [:]
            for txn in data {
                grouped[txn.date, default: []].append(txn)
            }
            for (date, txns) in grouped {
                transactionsByDate[date] = txns
            }
        } catch {
            print("❌ loadMonthlyTransactions error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }

    func createTransaction(from card: SpendingCard, date: String, amount: Double) async throws -> Transaction {
        guard let uid = userId else { throw AppError.notAuthenticated }
        let existingCount = (transactionsByDate[date] ?? []).count

        let payload = InsertTransactionPayload(
            userId: uid,
            sourceCardId: card.id,
            date: date,
            title: card.title,
            amount: amount,
            categoryId: card.categoryId,
            type: card.type,
            note: card.note,
            position: existingCount
        )

        let txn: Transaction = try await supabase
            .from("transactions")
            .insert(payload)
            .select("*, category:categories(*)")
            .single()
            .execute()
            .value

        transactionsByDate[date, default: []].append(txn)

        // Increment card use count
        _ = try? await supabase.rpc("increment_card_use_count", params: ["card_id": card.id]).execute()

        return txn
    }

    func updateTransaction(id: UUID, date: String, title: String, amount: Double, type: TransactionType, categoryId: UUID?, note: String?) async throws {
        let payload = UpdateTransactionPayload(
            title: title,
            amount: amount,
            type: type,
            categoryId: categoryId,
            note: note.flatMap { $0.isEmpty ? nil : $0 },
            updatedAt: ISO8601DateFormatter().string(from: Date())
        )
        try await supabase
            .from("transactions")
            .update(payload)
            .eq("id", value: id)
            .execute()

        // Re-fetch with category join so the UI reflects the latest state (incl. category icon/name)
        let updated: Transaction = try await supabase
            .from("transactions")
            .select("*, category:categories(*)")
            .eq("id", value: id)
            .single()
            .execute()
            .value

        if var txns = transactionsByDate[date], let idx = txns.firstIndex(where: { $0.id == id }) {
            txns[idx] = updated
            transactionsByDate[date] = txns
        }
    }

    func deleteTransaction(id: UUID, date: String) async throws {
        try await supabase.from("transactions").delete().eq("id", value: id).execute()
        transactionsByDate[date]?.removeAll { $0.id == id }
    }

    func copyFromYesterday(to date: String) async throws {
        guard let uid = userId else { throw AppError.notAuthenticated }
        let yesterday = DateUtils.yesterday(from: date) ?? date
        let yesterdayTxns = transactionsByDate[yesterday] ?? []
        if yesterdayTxns.isEmpty { return }

        let existingCount = (transactionsByDate[date] ?? []).count
        let payloads = yesterdayTxns.enumerated().map { idx, t in
            InsertTransactionPayload(
                userId: uid,
                sourceCardId: t.sourceCardId,
                date: date,
                title: t.title,
                amount: t.amount,
                categoryId: t.categoryId,
                type: t.type,
                note: t.note,
                position: existingCount + idx
            )
        }
        let inserted: [Transaction] = try await supabase
            .from("transactions")
            .insert(payloads)
            .select("*, category:categories(*)")
            .execute()
            .value

        transactionsByDate[date, default: []] += inserted
    }
}

// MARK: - Errors

enum AppError: LocalizedError {
    case notAuthenticated
    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Bạn chưa đăng nhập"
        }
    }
}
