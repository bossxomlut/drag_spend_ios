import SwiftUI
import Supabase

struct RegisterView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSuccessAlert = false

    private var t: RegisterStrings { .forLang(appLanguage) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Logo
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.appIndigo)
                                .frame(width: 52, height: 52)
                            Image(systemName: "chart.line.downtrend.xyaxis")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        Text(t.title)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color.appSlate800)
                        Text(t.subtitle)
                            .font(.subheadline)
                            .foregroundColor(Color.appSlate400)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)

                    VStack(spacing: 16) {
                        // Name
                        FormField(label: t.name, placeholder: t.namePlaceholder) {
                            TextField(t.namePlaceholder, text: $name)
                                .textContentType(.name)
                        }

                        // Email
                        FormField(label: "Email", placeholder: "you@example.com") {
                            TextField("you@example.com", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                        }

                        // Password
                        FormField(label: t.passwordLabel, placeholder: t.passwordPlaceholder) {
                            SecureField(t.passwordPlaceholder, text: $password)
                                .textContentType(.newPassword)
                        }

                        // Confirm password
                        FormField(label: t.confirmLabel, placeholder: t.confirmPlaceholder) {
                            SecureField(t.confirmPlaceholder, text: $confirmPassword)
                                .textContentType(.newPassword)
                        }

                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        // Register button
                        Button(action: handleRegister) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)
                                }
                                Text(isLoading ? t.loading : t.submit)
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.appIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(isLoading || !isFormValid)
                        .opacity((isLoading || !isFormValid) ? 0.6 : 1)
                    }
                    .padding(20)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color.appSlate50.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .alert(t.successTitle, isPresented: $showSuccessAlert) {
                Button(t.successOk) { dismiss() }
            } message: {
                Text(t.successMessage)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(t.close) { dismiss() }
                        .foregroundColor(Color.appIndigo)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    LangToggle()
                }
            }
        }
    }

    private var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty && password.count >= 6 && password == confirmPassword
    }

    private func handleRegister() {
        guard isFormValid else {
            errorMessage = password != confirmPassword ? t.errorMismatch : t.errorIncomplete
            return
        }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await supabase.auth.signUp(
                    email: email,
                    password: password,
                    data: ["name": .string(name)]
                )
                await MainActor.run { showSuccessAlert = true }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
            await MainActor.run { isLoading = false }
        }
    }
}

// MARK: - Localization

private struct RegisterStrings {
    let title: String
    let subtitle: String
    let name: String
    let namePlaceholder: String
    let passwordLabel: String
    let passwordPlaceholder: String
    let confirmLabel: String
    let confirmPlaceholder: String
    let submit: String
    let loading: String
    let close: String
    let errorMismatch: String
    let errorIncomplete: String
    let successTitle: String
    let successMessage: String
    let successOk: String

    static func forLang(_ lang: String) -> RegisterStrings {
        lang == "en"
        ? RegisterStrings(
            title: "Create account",
            subtitle: "Start tracking your expenses today",
            name: "Your name",
            namePlaceholder: "John Doe",
            passwordLabel: "Password",
            passwordPlaceholder: "At least 6 characters",
            confirmLabel: "Confirm password",
            confirmPlaceholder: "Re-enter password",
            submit: "Sign up",
            loading: "Creating account...",
            close: "Close",
            errorMismatch: "Passwords do not match",
            errorIncomplete: "Please fill in all fields",
            successTitle: "Check your email",
            successMessage: "We sent a confirmation link to your email. Please open it to activate your account before signing in.",
            successOk: "OK"
          )
        : RegisterStrings(
            title: "Tạo tài khoản",
            subtitle: "Bắt đầu quản lý chi tiêu ngay hôm nay",
            name: "Tên của bạn",
            namePlaceholder: "Nguyễn Văn A",
            passwordLabel: "Mật khẩu",
            passwordPlaceholder: "Tối thiểu 6 ký tự",
            confirmLabel: "Xác nhận mật khẩu",
            confirmPlaceholder: "Nhập lại mật khẩu",
            submit: "Đăng ký",
            loading: "Đang tạo tài khoản...",
            close: "Đóng",
            errorMismatch: "Mật khẩu không khớp",
            errorIncomplete: "Vui lòng điền đầy đủ thông tin",
            successTitle: "Kiểm tra hộp thư",
            successMessage: "Chúng tôi đã gửi link xác minh đến email của bạn. Vui lòng mở email và nhấn vào link để kích hoạt tài khoản trước khi đăng nhập.",
            successOk: "OK"
          )
    }
}

// MARK: - Reusable form field

private struct FormField<Field: View>: View {
    let label: String
    let placeholder: String
    @ViewBuilder let field: () -> Field

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundColor(Color.appSlate700)
            field()
                .padding(12)
                .background(Color.appSlate50)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.appSlate200, lineWidth: 1)
                )
        }
    }
}
