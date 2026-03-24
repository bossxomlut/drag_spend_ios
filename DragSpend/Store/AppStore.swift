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
    @Published var isCheckingAccountStatus: Bool = false
    /// True after the very first initialSession event is fully resolved (profile check done or no session).
    /// Used to distinguish cold-start auth check from post-login auth check in the router.
    @Published var hasCompletedInitialCheck: Bool = false
    @Published var needsLanguageSetup: Bool = false
    @Published var pendingDeletionDate: Date? = nil
    /// True when app is launched with an existing session — requires local re-authentication (Face ID or password).
    @Published var requiresLocalAuth: Bool = false
    /// True while the forgot-password OTP flow is in progress — prevents the OTP sign-in from
    /// triggering navigation to the dashboard.
    @Published var isResettingPassword: Bool = false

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
        AppLog.event("Auth", "Listener khởi động", logger: .auth)
        Task {
            for await (event, session) in supabase.auth.authStateChanges {
                let uid = session?.user.email ?? session?.user.id.uuidString ?? "nil"
                AppLog.event("Auth", "Sự kiện xác thực", data: "event=\(event) • user=\(uid)", logger: .auth)
                // During forgot-password flow, skip all events except signedOut (which clears the flag)
                if isResettingPassword {
                    if event == .signedOut { isResettingPassword = false } else { continue }
                }
                self.isAuthenticated = session != nil
                self.userId = session.flatMap { UUID(uuidString: $0.user.id.uuidString) }
                // First event is always initialSession — auth state is now known
                if isCheckingAuth { isCheckingAuth = false }
                // No session on first launch — initial check is done, go straight to login
                if event == .initialSession, session == nil {
                    self.hasCompletedInitialCheck = true
                }
                // Existing session on cold start — require local re-auth (Face ID or password)
                if event == .initialSession, session != nil {
                    self.requiresLocalAuth = true
                }
                if event == .signedIn || event == .initialSession, session != nil {
                    self.isCheckingAccountStatus = true
                    await ensureProfile()
                    if !needsLanguageSetup && pendingDeletionDate == nil {
                        // Load categories, cards, and today's transactions in parallel for faster startup
                        async let categoriesTask: () = loadCategories()
                        async let cardsTask: () = loadCards()
                        async let todayTask: () = loadTransactions(for: DateUtils.todayString())
                        _ = await (categoriesTask, cardsTask, todayTask)
                    }
                }
                if event == .signedOut {
                    AppLog.event("Auth", "Đăng xuất  —  xóa toàn bộ dữ liệu local", logger: .auth)
                    self.categories = []
                    self.cards = []
                    self.transactionsByDate = [:]
                    self.needsLanguageSetup = false
                    self.isCheckingAccountStatus = false
                    self.requiresLocalAuth = false
                }
            }
        }
    }

    // MARK: - Local auth gate
    func clearLocalAuth() {
        requiresLocalAuth = false
    }

    // MARK: - Profile
    func ensureProfile() async {
        AppLog.start("Profile", "Kiểm tra & khởi tạo profile", logger: .data)
        defer {
            self.isCheckingAccountStatus = false
            self.hasCompletedInitialCheck = true   // idempotent: marks initial check done
        }
        guard let user = try? await supabase.auth.user() else {
            AppLog.warn("Profile", "Không tìm thấy user trong session", logger: .auth)
            return
        }
        let uid = user.id

        // Check profile BEFORE upsert to detect soft-deleted accounts
        struct ProfileRow: Decodable { let language: String?; let deletedAt: String? }
        let existing: ProfileRow? = try? await supabase
            .from("profiles")
            .select("language, deleted_at")
            .eq("id", value: uid.uuidString)
            .single()
            .execute()
            .value

        // Account is soft-deleted — block immediately, then sign out
        if let deletedAtStr = existing?.deletedAt {
            AppLog.warn("Profile", "Tài khoản đang chờ xoá — buộc đăng xuất", logger: .auth)
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let date = iso.date(from: deletedAtStr) ?? Date()
            self.isAuthenticated = false
            self.pendingDeletionDate = date
            try? await supabase.auth.signOut()
            return
        }

        _ = try? await supabase
            .from("profiles")
            .upsert(["id": uid.uuidString, "name": user.userMetadata["name"]?.stringValue ?? ""],
                    onConflict: "id")
            .execute()
        AppLog.ok("Profile", "Upsert profile", res: "uid=\(uid.uuidString)", logger: .data)

        if existing?.language == nil {
            AppLog.event("Profile", "Chưa có ngôn ngữ — yêu cầu chọn ngôn ngữ", logger: .data)
            self.needsLanguageSetup = true
        }
    }

    func completeLanguageSetup(language: String) async throws {
        AppLog.start("Profile", "Khởi tạo dữ liệu", req: "lang=\(language)", logger: .data)
        guard let user = try? await supabase.auth.user() else { return }
        let uid = user.id

        struct Params: Encodable {
            let userId: String
            let name: String?
            let language: String
            enum CodingKeys: String, CodingKey {
                case userId = "p_user_id"
                case name = "p_name"
                case language = "p_language"
            }
        }
        try await supabase
            .rpc("ensure_user_seeded", params: Params(
                userId: uid.uuidString,
                name: user.userMetadata["name"]?.stringValue,
                language: language
            ))
            .execute()

        AppLog.ok("Profile", "ensure_user_seeded thành công", res: "lang=\(language)", logger: .data)
        self.needsLanguageSetup = false
        await loadCategories()
        await loadCards()
    }

    // MARK: - Categories
    func loadCategories() async {
        AppLog.start("Danh mục", "Tải danh sách", logger: .data)
        do {
            let data: [Category] = try await supabase
                .from("categories")
                .select()
                .order("type")
                .order("name")
                .execute()
                .value
            self.categories = data
            AppLog.ok("Danh mục", "Tải danh sách", res: "\(data.count) danh mục", logger: .data)
        } catch {
            AppLog.fail("Danh mục", "Tải danh sách", error: error, logger: .data)
            self.errorMessage = error.localizedDescription
        }
    }

    // MARK: - Cards
    func loadCards() async {
        AppLog.start("Thẻ", "Tải danh sách", logger: .data)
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
            AppLog.ok("Thẻ", "Tải danh sách", res: "\(data.count) thẻ", logger: .data)
        } catch {
            AppLog.fail("Thẻ", "Tải danh sách", error: error, logger: .data)
            self.errorMessage = error.localizedDescription
        }
    }

    func createCard(title: String, type: TransactionType, categoryId: UUID?, note: String?, variants: [VariantInput]) async throws {
        let variantCount = variants.filter { !$0.amount.isEmpty }.count
        AppLog.start("Thẻ", "Tạo thẻ mới", req: "title=\"\(title)\" • type=\(type) • variants=\(variantCount) mức", logger: .data)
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
        AppLog.ok("Thẻ", "Tạo thẻ mới", res: "id=\(full.id) • tổng=\(cards.count) thẻ trong danh sách", logger: .data)
    }

    func updateCard(id: UUID, title: String, type: TransactionType, categoryId: UUID?, note: String?, variants: [VariantInput]) async throws {
        let variantCount = variants.filter { !$0.amount.isEmpty }.count
        AppLog.start("Thẻ", "Cập nhật thẻ", req: "id=\(id) • title=\"\(title)\" • type=\(type) • variants=\(variantCount) mức", logger: .data)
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
        AppLog.ok("Thẻ", "Cập nhật thẻ", res: "id=\(id)", logger: .data)
    }

    func deleteCard(id: UUID) async throws {
        AppLog.start("Thẻ", "Xóa thẻ", req: "id=\(id)", logger: .data)
        try await supabase.from("spending_cards").delete().eq("id", value: id).execute()
        cards.removeAll { $0.id == id }
        AppLog.ok("Thẻ", "Xóa thẻ", res: "còn lại \(cards.count) thẻ trong danh sách", logger: .data)
    }

    func setDefaultVariant(cardId: UUID, variantId: UUID) async throws {
        AppLog.start("Thẻ", "Đặt mức giá mặc định", req: "cardId=\(cardId) • variantId=\(variantId)", logger: .data)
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
        AppLog.ok("Thẻ", "Đặt mức giá mặc định", res: "variantId=\(variantId)", logger: .data)
    }

    // MARK: - Transactions
    func loadTransactions(for date: String) async {
        AppLog.start("Giao dịch", "Tải theo ngày", req: "date=\(date)", logger: .data)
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
            AppLog.ok("Giao dịch", "Tải theo ngày", res: "\(data.count) giao dịch • date=\(date)", logger: .data)
        } catch {
            AppLog.fail("Giao dịch", "Tải theo ngày", error: error, logger: .data)
            self.errorMessage = error.localizedDescription
        }
    }

    func loadMonthlyTransactions(for yearMonth: String) async {
        AppLog.start("Giao dịch", "Tải theo tháng", req: "month=\(yearMonth)", logger: .data)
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
            AppLog.ok("Giao dịch", "Tải theo tháng", res: "\(data.count) giao dịch • \(grouped.count) ngày có dữ liệu", logger: .data)
        } catch {
            AppLog.fail("Giao dịch", "Tải theo tháng", error: error, logger: .data)
            self.errorMessage = error.localizedDescription
        }
    }

    func createTransaction(from card: SpendingCard, date: String, amount: Double) async throws -> Transaction {
        AppLog.start("Giao dịch", "Thêm giao dịch", req: "thẻ=\"\(card.title)\" • ngày=\(date) • số tiền=\(Int(amount))", logger: .data)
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
        AppLog.ok("Giao dịch", "Thêm giao dịch", res: "id=\(txn.id) • tổng=\((transactionsByDate[date] ?? []).count) giao dịch ngày \(date)", logger: .data)

        // Increment card use count
        _ = try? await supabase.rpc("increment_card_use_count", params: ["card_id": card.id]).execute()

        return txn
    }

    func updateTransaction(id: UUID, date: String, title: String, amount: Double, type: TransactionType, categoryId: UUID?, note: String?) async throws {
        AppLog.start("Giao dịch", "Cập nhật giao dịch", req: "id=\(id) • title=\"\(title)\" • số tiền=\(Int(amount)) • type=\(type)", logger: .data)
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
        AppLog.ok("Giao dịch", "Cập nhật giao dịch", res: "id=\(id)", logger: .data)
    }

    func deleteTransaction(id: UUID, date: String) async throws {
        AppLog.start("Giao dịch", "Xóa giao dịch", req: "id=\(id) • date=\(date)", logger: .data)
        try await supabase.from("transactions").delete().eq("id", value: id).execute()
        transactionsByDate[date]?.removeAll { $0.id == id }
        AppLog.ok("Giao dịch", "Xóa giao dịch", res: "còn lại \((transactionsByDate[date] ?? []).count) giao dịch ngày \(date)", logger: .data)
    }

    func copyFromYesterday(to date: String) async throws {
        guard let uid = userId else { throw AppError.notAuthenticated }
        let yesterday = DateUtils.yesterday(from: date) ?? date
        AppLog.start("Giao dịch", "Sao chép từ hôm qua", req: "source=\(yesterday) → target=\(date)", logger: .data)
        let yesterdayTxns = transactionsByDate[yesterday] ?? []
        if yesterdayTxns.isEmpty {
            AppLog.event("Giao dịch", "Sao chép từ hôm qua  —  bỏ qua, không có giao dịch ngày \(yesterday)", logger: .data)
            return
        }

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
        AppLog.ok("Giao dịch", "Sao chép từ hôm qua", res: "đã sao chép \(inserted.count) giao dịch sang \(date)", logger: .data)
    }

    // MARK: - Search Transactions
    func searchTransactions(
        query: String,
        categoryIds: Set<UUID>,
        startDate: String?,
        endDate: String?
    ) async -> [Transaction] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespaces)
        AppLog.start("Giao dịch", "Tìm kiếm", req: "query=\"\(trimmedQuery)\" • categories=\(categoryIds.count) • start=\(startDate ?? "nil") • end=\(endDate ?? "nil")", logger: .data)

        // Default to last 3 months if no date range specified (like Android)
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let today = Date()
        let threeMonthsAgo = Calendar.current.date(byAdding: .month, value: -3, to: today)!

        let effectiveStart = startDate ?? dateFormatter.string(from: threeMonthsAgo)
        let effectiveEnd = endDate ?? dateFormatter.string(from: today)
        // Exclusive end date for lt() operator
        let exclusiveEnd: String
        if let endD = dateFormatter.date(from: effectiveEnd),
           let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: endD) {
            exclusiveEnd = dateFormatter.string(from: nextDay)
        } else {
            exclusiveEnd = effectiveEnd
        }

        AppLog.event("Giao dịch", "Tìm kiếm", data: "Querying start=\(effectiveStart) • exclusiveEnd=\(exclusiveEnd)", logger: .data)

        do {
            // Fetch transactions within date range from server
            let data: [Transaction] = try await supabase
                .from("transactions")
                .select("*, category:categories(*)")
                .gte("date", value: effectiveStart)
                .lt("date", value: exclusiveEnd)
                .order("date", ascending: false)
                .order("position")
                .execute()
                .value

            AppLog.event("Giao dịch", "Tìm kiếm", data: "Server returned \(data.count) transactions", logger: .data)

            // Client-side filtering: full-text search + category filter
            // Full-text: split query into words, search in title + note + category name
            // All words must match somewhere (AND logic)
            let searchWords = trimmedQuery.lowercased().split(separator: " ").map(String.init).filter { !$0.isEmpty }

            let filtered = data.filter { tx in
                // Category filter (OR logic: any selected category matches)
                let matchesCategory = categoryIds.isEmpty || (tx.categoryId.map { categoryIds.contains($0) } ?? false)

                // Query filter (AND logic: all words must match)
                let matchesQuery: Bool
                if searchWords.isEmpty {
                    matchesQuery = true
                } else {
                    let searchableText = [
                        tx.title.lowercased(),
                        tx.note?.lowercased() ?? "",
                        tx.category?.name.lowercased() ?? ""
                    ].joined(separator: " ")
                    matchesQuery = searchWords.allSatisfy { searchableText.contains($0) }
                }

                return matchesCategory && matchesQuery
            }

            AppLog.ok("Giao dịch", "Tìm kiếm", res: "\(filtered.count) kết quả sau khi lọc", logger: .data)
            return filtered
        } catch {
            AppLog.fail("Giao dịch", "Tìm kiếm", error: error, logger: .data)
            return []
        }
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
