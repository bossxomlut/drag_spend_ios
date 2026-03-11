import SwiftUI
import Supabase

struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showRegister = false

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [Color(hex: "#0f172a"), Color(hex: "#1e293b")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    Spacer().frame(height: 60)

                    // Logo
                    VStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.appIndigo)
                                .frame(width: 52, height: 52)
                            Image(systemName: "chart.line.downtrend.xyaxis")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        Text("Drag Spend")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                        Text("Quản lý thu chi thông minh")
                            .font(.subheadline)
                            .foregroundColor(Color(hex: "#94a3b8"))
                    }

                    // Form card
                    VStack(spacing: 20) {
                        Text("Đăng nhập")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(Color.appSlate800)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        // Email field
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
                                .background(Color.appSlate50)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.appSlate200, lineWidth: 1)
                                )
                        }

                        // Password field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Mật khẩu")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(Color.appSlate700)
                            SecureField("••••••••", text: $password)
                                .textContentType(.password)
                                .padding(12)
                                .background(Color.appSlate50)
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

                        // Login button
                        Button(action: handleLogin) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)
                                }
                                Text(isLoading ? "Đang đăng nhập..." : "Đăng nhập")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.appIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(isLoading || email.isEmpty || password.isEmpty)
                        .opacity((isLoading || email.isEmpty || password.isEmpty) ? 0.6 : 1)

                        // Register link
                        HStack(spacing: 4) {
                            Text("Chưa có tài khoản?")
                                .font(.subheadline)
                                .foregroundColor(Color.appSlate600)
                            Button("Đăng ký") {
                                showRegister = true
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(Color.appIndigo)
                        }
                    }
                    .padding(24)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.15), radius: 20, x: 0, y: 8)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .sheet(isPresented: $showRegister) {
            RegisterView()
        }
    }

    private func handleLogin() {
        guard !email.isEmpty, !password.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        AppLog.start("Auth", "Đăng nhập",
                     debugReq: "email=\(email) • password=\(password)",
                     req: "email=\(email)",
                     logger: .auth)
        Task {
            do {
                try await supabase.auth.signIn(email: email, password: password)
                AppLog.ok("Auth", "Đăng nhập", res: "email=\(email)", logger: .auth)
            } catch {
                AppLog.fail("Auth", "Đăng nhập", error: error, logger: .auth)
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
            await MainActor.run { isLoading = false }
        }
    }
}
