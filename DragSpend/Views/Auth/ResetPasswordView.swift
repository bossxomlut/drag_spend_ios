import SwiftUI
import Auth

struct ResetPasswordView: View {
    let onComplete: () -> Void

    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var didComplete = false

    private var t: ResetPasswordStrings { .forLang(appLanguage) }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                ZStack {
                    Circle()
                        .fill(Color.appIndigo.opacity(0.12))
                        .frame(width: 72, height: 72)
                    Image(systemName: "lock.shield")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(Color.appIndigo)
                }
                .padding(.top, 8)

                if didComplete {
                    successContent
                } else {
                    formContent
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 32)
        }
        .background(Color.appSlate50.ignoresSafeArea())
        .navigationTitle(t.navTitle)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isLoading || didComplete)
    }

    // MARK: - Form

    private var formContent: some View {
        VStack(spacing: 20) {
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
                    Text(t.newPasswordLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(Color.appSlate700)
                    SecureField("••••••••", text: $password)
                        .textContentType(.newPassword)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.appSlate200, lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(t.confirmPasswordLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(Color.appSlate700)
                    SecureField("••••••••", text: $confirmPassword)
                        .textContentType(.newPassword)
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

                Button(action: handleReset) {
                    HStack(spacing: 8) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.9)
                        }
                        Text(isLoading ? t.saving : t.save)
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.appIndigo)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(isLoading || password.isEmpty || confirmPassword.isEmpty)
                .opacity((isLoading || password.isEmpty || confirmPassword.isEmpty) ? 0.6 : 1)
            }
        }
        .padding(20)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    // MARK: - Success

    private var successContent: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundColor(.green)

            Text(t.successTitle)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Color.appSlate800)

            Text(t.successBody)
                .font(.subheadline)
                .foregroundColor(Color.appSlate500)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onComplete) {
                Text(t.backToLogin)
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.appIndigo)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.top, 4)
        }
        .padding(20)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    // MARK: - Action

    private func handleReset() {
        guard password == confirmPassword else {
            errorMessage = t.passwordMismatch
            return
        }
        guard password.count >= 6 else {
            errorMessage = t.passwordTooShort
            return
        }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await supabase.auth.update(user: UserAttributes(password: password))
                // signedOut event in auth listener will clear isResettingPassword
                try? await supabase.auth.signOut()
                await MainActor.run {
                    isLoading = false
                    didComplete = true
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Localization

private struct ResetPasswordStrings {
    let navTitle: String
    let heading: String
    let description: String
    let newPasswordLabel: String
    let confirmPasswordLabel: String
    let save: String
    let saving: String
    let passwordMismatch: String
    let passwordTooShort: String
    let successTitle: String
    let successBody: String
    let backToLogin: String

    static func forLang(_ lang: String) -> ResetPasswordStrings {
        lang == "en"
        ? ResetPasswordStrings(
            navTitle: "New Password",
            heading: "Create new password",
            description: "Enter your new password below.",
            newPasswordLabel: "New password",
            confirmPasswordLabel: "Confirm password",
            save: "Save Password",
            saving: "Saving...",
            passwordMismatch: "Passwords do not match.",
            passwordTooShort: "Password must be at least 6 characters.",
            successTitle: "Password updated!",
            successBody: "Your password has been changed. Please sign in with your new password.",
            backToLogin: "Back to Sign In"
          )
        : ResetPasswordStrings(
            navTitle: "Mật khẩu mới",
            heading: "Tạo mật khẩu mới",
            description: "Nhập mật khẩu mới của bạn bên dưới.",
            newPasswordLabel: "Mật khẩu mới",
            confirmPasswordLabel: "Xác nhận mật khẩu",
            save: "Lưu mật khẩu",
            saving: "Đang lưu...",
            passwordMismatch: "Mật khẩu không khớp.",
            passwordTooShort: "Mật khẩu phải có ít nhất 6 ký tự.",
            successTitle: "Đổi mật khẩu thành công!",
            successBody: "Mật khẩu đã được cập nhật. Vui lòng đăng nhập lại bằng mật khẩu mới.",
            backToLogin: "Về trang đăng nhập"
          )
    }
}
