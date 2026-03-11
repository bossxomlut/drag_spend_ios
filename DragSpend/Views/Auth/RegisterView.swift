import SwiftUI
import Supabase

struct RegisterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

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
                        Text("Tạo tài khoản")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color.appSlate800)
                        Text("Bắt đầu quản lý chi tiêu ngay hôm nay")
                            .font(.subheadline)
                            .foregroundColor(Color.appSlate400)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)

                    VStack(spacing: 16) {
                        // Name
                        FormField(label: "Tên của bạn", placeholder: "Nguyễn Văn A") {
                            TextField("Nguyễn Văn A", text: $name)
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
                        FormField(label: "Mật khẩu", placeholder: "Tối thiểu 6 ký tự") {
                            SecureField("Tối thiểu 6 ký tự", text: $password)
                                .textContentType(.newPassword)
                        }

                        // Confirm password
                        FormField(label: "Xác nhận mật khẩu", placeholder: "Nhập lại mật khẩu") {
                            SecureField("Nhập lại mật khẩu", text: $confirmPassword)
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
                                Text(isLoading ? "Đang tạo tài khoản..." : "Đăng ký")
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
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color.appSlate50.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Đóng") { dismiss() }
                        .foregroundColor(Color.appIndigo)
                }
            }
        }
    }

    private var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty && password.count >= 6 && password == confirmPassword
    }

    private func handleRegister() {
        guard isFormValid else {
            errorMessage = password != confirmPassword ? "Mật khẩu không khớp" : "Vui lòng điền đầy đủ thông tin"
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
                await MainActor.run { dismiss() }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
            await MainActor.run { isLoading = false }
        }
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
