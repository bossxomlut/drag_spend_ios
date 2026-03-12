import Foundation
import CoreTransferable
import UniformTypeIdentifiers

// MARK: - Enums

enum TransactionType: String, Codable, CaseIterable, Equatable, Hashable {
    case income
    case expense

    var label: String {
        switch self {
        case .income: return "Thu nhập"
        case .expense: return "Chi tiêu"
        }
    }
}

// MARK: - DB Models

struct Profile: Codable, Identifiable {
    let id: UUID
    var name: String?
    var currency: String
    var language: String?
    let createdAt: String
}

struct Category: Codable, Identifiable, Hashable {
    let id: UUID
    let userId: UUID
    var name: String
    var icon: String
    var color: String
    var type: TransactionType
    let createdAt: String
}

struct CardVariant: Codable, Identifiable, Hashable {
    let id: UUID
    let cardId: UUID
    var label: String?
    var amount: Double
    var isDefault: Bool
    var position: Int
    let createdAt: String
}

struct SpendingCard: Codable, Identifiable, Hashable {
    let id: UUID
    let userId: UUID
    var title: String
    var categoryId: UUID?
    var type: TransactionType
    var note: String?
    var position: Int
    var useCount: Int
    let createdAt: String
    let updatedAt: String
    var category: Category?
    var variants: [CardVariant]?

    var defaultVariant: CardVariant? {
        variants?.first(where: { $0.isDefault }) ?? variants?.sorted(by: { $0.position < $1.position }).first
    }

    var defaultAmount: Double { defaultVariant?.amount ?? 0 }
}

struct Transaction: Codable, Identifiable, Hashable {
    let id: UUID
    let userId: UUID
    var sourceCardId: UUID?
    var date: String // YYYY-MM-DD
    var title: String
    var amount: Double
    var categoryId: UUID?
    var type: TransactionType
    var note: String?
    var position: Int
    let createdAt: String
    let updatedAt: String
    var category: Category?
}

// MARK: - Transferable (drag & drop iOS 16+)

extension SpendingCard: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
    }
}

// MARK: - Insert Payloads

struct InsertTransactionPayload: Encodable {
    let userId: UUID
    let sourceCardId: UUID?
    let date: String
    let title: String
    let amount: Double
    let categoryId: UUID?
    let type: TransactionType
    let note: String?
    let position: Int
}

struct InsertCardPayload: Encodable {
    let userId: UUID
    let title: String
    let categoryId: UUID?
    let type: TransactionType
    let note: String?
}

struct InsertVariantPayload: Encodable {
    let cardId: UUID
    let label: String?
    let amount: Double
    let isDefault: Bool
    let position: Int
}

struct VariantInput: Identifiable {
    var id = UUID()
    var label: String = ""
    var amount: String = ""
    var isDefault: Bool = false
}

struct UpdateTransactionPayload: Encodable {
    let title: String
    let amount: Double
    let type: TransactionType
    let categoryId: UUID?
    let note: String?
    let updatedAt: String
}
