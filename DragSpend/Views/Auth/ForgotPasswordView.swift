import SwiftUI

// MARK: - Navigation route (shared across the forgot-password stack)

enum ForgotPasswordRoute: Hashable {
    case otp(email: String)
    case resetPassword
}

// MARK: - Per-user daily rate limiter (client-side, UserDefaults)

struct ForgotPasswordRateLimit {
    static let maxPerDay = 5

    private struct Entry: Codable {
        let date: Date
        let count: Int
    }

    private static func key(for email: String) -> String {
        "fpRL_\(email.lowercased().trimmingCharacters(in: .whitespaces))"
    }

    static func canRequest(email: String) -> Bool { remaining(email: email) > 0 }

    static func remaining(email: String) -> Int {
        let today = Calendar.current.startOfDay(for: Date())
        if let data = UserDefaults.standard.data(forKey: key(for: email)),
           let entry = try? JSONDecoder().decode(Entry.self, from: data),
           entry.date >= today {
            return max(0, maxPerDay - entry.count)
        }
        return maxPerDay
    }

    static func record(email: String) {
        let today = Calendar.current.startOfDay(for: Date())
        let k = key(for: email)
        var count = 1
        if let data = UserDefaults.standard.data(forKey: k),
           let entry = try? JSONDecoder().decode(Entry.self, from: data),
           entry.date >= today {
            count = entry.count + 1
        }
        if let encoded = try? JSONEncoder().encode(Entry(date: today, count: count)) {
            UserDefaults.standard.set(encoded, forKey: k)
        }
    }
}

// MARK: - View

struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: AppStore
    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    @State private var email = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var path = NavigationPath()

    private var t: ForgotPasswordStrings { .forLang(appLanguage) }
    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 28) {
                    ZStack {
                        Circle()
                            .fill(Color.appIndigo.opacity(0.12))
                            .frame(width: 72, height: 72)
                        Image(systemName: "lock.rotation")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundColor(Color.appIndigo)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 8) {
                        Text(t.heading)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color.appSlate800)
                        Text(t.description)
                            .font(.subheadline)
                            .foregroundColor(Color.appSlate500)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Email")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(Color.appSlate700)
                            TextField("you@example.com", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(Color.appSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.appSlate200, lineWidth: 1)
                                )
                        }

                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Button(action: handleSend) {
                            HStack(spacing: 8) {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)
                                }
                                Text(isLoading ? t.sending : t.send)
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.appIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(isLoading || trimmedEmail.isEmpty)
                        .opacity((isLoading || trimmedEmail.isEmpty) ? 0.6 : 1)
                    }
                    .padding(20)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 32)
            }
            .background(Color.appSlate50.ignoresSafeArea())
            .navigationTitle(t.navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t.cancel) { dismiss() }
                        .foregroundColor(Color.appIndigo)
                }
            }
            .navigationDestination(for: ForgotPasswordRoute.self) { route in
                switch route {
                case .otp(let e):
                    OTPVerificationView(email: e, path: $path)
                case .resetPassword:
                    ResetPasswordView(onComplete: { dismiss() })
                }
            }
        }
    }

    // MARK: - Action

    private func handleSend() {
        guard !trimmedEmail.isEmpty else { return }
        guard ForgotPasswordRateLimit.canRequest(email: trimmedEmail) else {
            errorMessage = t.rateLimitExceeded
            return
        }
        isLoading = true
        errorMessage = nil
        store.isResettingPassword = true
        Task {
            do {
                try await supabase.auth.signInWithOTP(email: trimmedEmail, shouldCreateUser: false)
                ForgotPasswordRateLimit.record(email: trimmedEmail)
                await MainActor.run {
                    isLoading = false
                    path.append(ForgotPasswordRoute.otp(email: trimmedEmail))
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    store.isResettingPassword = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Localization

private struct ForgotPasswordStrings {
    let navTitle: String
    let cancel: String
    let heading: String
    let description: String
    let send: String
    let sending: String
    let rateLimitExceeded: String

    static func forLang(_ lang: String) -> ForgotPasswordStrings {
        lang == "en"
        ? ForgotPasswordStrings(
            navTitle: "Forgot Password",
            cancel: "Cancel",
            heading: "Reset your password",
            description: "Enter your account email and we'll send a 6-digit OTP code to verify your identity.",
            send: "Send OTP",
            sending: "Sending...",
            rateLimitExceeded: "Daily limit reached (5 requests). Please try again tomorrow."
          )
        : ForgotPasswordStrings(
            navTitle: "Quên mật khẩu",
            cancel: "Hủy",
            heading: "Đặt lại mật khẩu",
            description: "Nhập email tài khoản của bạn. Chúng tôi sẽ gửi mã OTP 6 chữ số để xác minh danh tính.",
            send: "Gửi mã OTP",
            sending: "Đang gửi...",
            rateLimitExceeded: "Bạn đã gửi quá 5 lần trong ngày. Vui lòng thử lại vào ngày mai."
          )
    }
}
