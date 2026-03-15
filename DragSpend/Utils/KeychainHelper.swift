import Foundation
import Security

/// A minimal Keychain helper for securely persisting Face ID credentials.
enum KeychainHelper {
    private static let service = Bundle.main.bundleIdentifier ?? "com.dragspend.app"
    private static let emailKey = "faceIdEmail"
    private static let passwordKey = "faceIdPassword"

    static func saveCredentials(email: String, password: String) {
        save(key: emailKey, value: email)
        save(key: passwordKey, value: password)
    }

    static func loadCredentials() -> (email: String, password: String)? {
        guard
            let email = load(key: emailKey),
            let password = load(key: passwordKey)
        else { return nil }
        return (email, password)
    }

    static func deleteCredentials() {
        delete(key: emailKey)
        delete(key: passwordKey)
    }

    // MARK: - Private helpers

    private static func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key
        ]
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData: data] as CFDictionary)
        if status == errSecItemNotFound {
            var newItem = query
            newItem[kSecValueData] = data
            SecItemAdd(newItem as CFDictionary, nil)
        }
    }

    private static func load(key: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func delete(key: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
