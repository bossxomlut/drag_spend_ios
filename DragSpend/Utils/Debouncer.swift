import Foundation

/// A reusable debouncer that cancels the previous pending task when a new one is scheduled.
///
/// Usage in SwiftUI:
/// ```swift
/// @StateObject private var debouncer = Debouncer()
///
/// debouncer.schedule { await store.loadTransactions(for: newDate) }
/// ```
@MainActor
final class Debouncer: ObservableObject {

    /// Default debounce delay across the app. Change here to apply everywhere.
    static let defaultMilliseconds: Int = 100

    private var task: Task<Void, Never>?
    private let nanoseconds: UInt64

    init(milliseconds: Int = Debouncer.defaultMilliseconds) {
        self.nanoseconds = UInt64(milliseconds) * 1_000_000
    }

    func schedule(_ action: @escaping @Sendable () async -> Void) {
        task?.cancel()
        task = Task {
            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled else { return }
            await action()
        }
    }
}
