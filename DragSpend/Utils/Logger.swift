import OSLog

// MARK: - App-wide loggers (category per feature)

extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.dragspend"

    static let auth  = Logger(subsystem: subsystem, category: "Auth")
    static let data  = Logger(subsystem: subsystem, category: "Data")
    static let ui    = Logger(subsystem: subsystem, category: "UI")
    static let notif = Logger(subsystem: subsystem, category: "Notification")
}

// MARK: - Structured logger
//
// Format trong Xcode Console:
//
//   ▶  [Thẻ] Tạo thẻ mới  —  title="Cà phê" • type=Chi tiêu • variants=2 mức
//   ✅ [Thẻ] Tạo thẻ mới  —  id=abc123 • tổng=3 thẻ trong danh sách
//   🔴 [Thẻ] Tạo thẻ mới  —  THẤT BẠI: The request failed
//
//   📌 [Auth] Sự kiện xác thực  —  event=signedIn • user=test@email.com
//   ⚠️ [Profile] Không tìm thấy user trong session

enum AppLog {

    /// Bắt đầu 1 tác vụ. In ra: ▶  [Feature] Action  —  req
    static func start(_ feature: String, _ action: String, req: String = "", logger: Logger = .data) {
        #if DEBUG
        let line = req.isEmpty
            ? "▶  [\(feature)] \(action)"
            : "▶  [\(feature)] \(action)  —  \(req)"
        logger.debug("\(line, privacy: .public)")
        #endif
    }

    /// Overload cho trường hợp cần log sensitive data chỉ ở DEBUG (vd: password).
    /// - Parameter debugReq: thông tin đầy đủ, chỉ log trong DEBUG build
    /// - Parameter req: thông tin an toàn, log trong cả Release build
    static func start(_ feature: String, _ action: String, debugReq: String, req: String = "", logger: Logger = .data) {
        #if DEBUG
        start(feature, action, req: debugReq, logger: logger)
        #else
        start(feature, action, req: req, logger: logger)
        #endif
    }

    /// Tác vụ thành công. In ra: ✅ [Feature] Action  —  res
    static func ok(_ feature: String, _ action: String, res: String = "", logger: Logger = .data) {
        #if DEBUG
        let line = res.isEmpty
            ? "✅ [\(feature)] \(action)"
            : "✅ [\(feature)] \(action)  —  \(res)"
        logger.info("\(line, privacy: .public)")
        #endif
    }

    /// Tác vụ thất bại. In ra: 🔴 [Feature] Action  —  THẤT BẠI: localizedDescription
    static func fail(_ feature: String, _ action: String, error: Error, logger: Logger = .data) {
        let line = "🔴 [\(feature)] \(action)  —  THẤT BẠI: \(error.localizedDescription)"
        logger.error("\(line, privacy: .public)")
    }

    /// Sự kiện / thông tin trạng thái. In ra: 📌 [Feature] Note  —  data
    static func event(_ feature: String, _ note: String, data: String = "", logger: Logger = .data) {
        #if DEBUG
        let line = data.isEmpty
            ? "📌 [\(feature)] \(note)"
            : "📌 [\(feature)] \(note)  —  \(data)"
        logger.info("\(line, privacy: .public)")
        #endif
    }

    /// Cảnh báo. In ra: ⚠️ [Feature] Message
    static func warn(_ feature: String, _ message: String, logger: Logger = .data) {
        #if DEBUG
        logger.warning("⚠️  [\(feature)] \(message, privacy: .public)")
        #endif
    }
}

