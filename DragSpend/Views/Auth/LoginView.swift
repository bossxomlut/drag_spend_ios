import SwiftUI
import Supabase

struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    @State private var email = ""
    @State private var password = ""
    @AppStorage("faceIdEnabled") private var faceIdEnabled: Bool = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showRegister = false
    @State private var showForgotPassword = false
    @State private var isFaceIdLoading = false

    private var biometric: BiometricAuthService { .shared }

    private var t: LoginStrings { .forLang(appLanguage) }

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
                        Text(t.subtitle)
                            .font(.subheadline)
                            .foregroundColor(Color.appSlate400)
                        LangToggle()
                            .padding(.top, 4)
                    }

                    // Form card
                    VStack(spacing: 20) {
                        Text(t.heading)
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
                            HStack {
                                Text(t.passwordLabel)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(Color.appSlate700)
                                Spacer()
                                Button(t.forgotPassword) {
                                    showForgotPassword = true
                                }
                                .font(.caption.weight(.medium))
                                .foregroundColor(Color.appIndigo)
                            }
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
                                Text(isLoading ? t.loading : t.submit)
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

                        // Face ID button
                        if faceIdEnabled && biometric.isAvailable && KeychainHelper.loadCredentials() != nil {
                            Button(action: handleFaceIdLogin) {
                                HStack(spacing: 8) {
                                    if isFaceIdLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: Color.appIndigo))
                                            .scaleEffect(0.9)
                                    } else {
                                        Image(systemName: biometric.biometryType == .faceID ? "faceid" : "touchid")
                                            .font(.system(size: 18, weight: .semibold))
                                    }
                                    Text(t.faceIdButton)
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.appSlate100)
                                .foregroundColor(Color.appIndigo)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.appIndigo.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .disabled(isFaceIdLoading || isLoading)
                        }

                        // Register link
                        HStack(spacing: 4) {
                            Text(t.noAccount)
                                .font(.subheadline)
                                .foregroundColor(Color.appSlate600)
                            Button(t.register) {
                                showRegister = true
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(Color.appIndigo)
                        }
                    }
                    .padding(24)
                    .background(Color.appSurface)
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
        .sheet(isPresented: $showForgotPassword, onDismiss: {
            store.isResettingPassword = false
        }) {
            ForgotPasswordView()
        }
        .onAppear {
            if let creds = KeychainHelper.loadCredentials() {
                email = creds.email
            }
            if faceIdEnabled && biometric.isAvailable && KeychainHelper.loadCredentials() != nil {
                Task { await triggerFaceIdOnAppear() }
            }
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
                // Silently save credentials and enable Face ID for future launches
                if biometric.isAvailable {
                    KeychainHelper.saveCredentials(email: email, password: password)
                    await MainActor.run { faceIdEnabled = true }
                }
                await MainActor.run { store.clearLocalAuth() }
            } catch {
                AppLog.fail("Auth", "Đăng nhập", error: error, logger: .auth)
                await MainActor.run {
                    let desc = error.localizedDescription.lowercased()
                    if desc.contains("not confirmed") || desc.contains("email_not_confirmed") {
                        errorMessage = t.errorEmailNotConfirmed
                    } else if desc.contains("invalid") || desc.contains("credentials") || desc.contains("wrong") || desc.contains("invalid login") {
                        errorMessage = t.errorInvalidCredentials
                    } else {
                        errorMessage = t.errorInvalidCredentials
                    }
                }
            }
            await MainActor.run { isLoading = false }
        }
    }

    private func handleFaceIdLogin() {
        isFaceIdLoading = true
        errorMessage = nil
        Task {
            let success = await biometric.authenticate(reason: appLanguage == "en"
                ? "Sign in to Drag Spend"
                : "Đăng nhập vào Drag Spend")
            guard success else {
                await MainActor.run { isFaceIdLoading = false }
                return
            }
            if store.isAuthenticated {
                // Session still valid — just clear the local auth gate, no API call needed
                await MainActor.run {
                    store.clearLocalAuth()
                    isFaceIdLoading = false
                }
                return
            }
            // Session expired — sign in again with stored credentials
            guard let creds = KeychainHelper.loadCredentials() else {
                await MainActor.run {
                    isFaceIdLoading = false
                    faceIdEnabled = false
                }
                return
            }
            AppLog.start("Auth", "Đăng nhập Face ID", req: "email=\(creds.email)", logger: .auth)
            do {
                try await supabase.auth.signIn(email: creds.email, password: creds.password)
                AppLog.ok("Auth", "Đăng nhập Face ID", res: "email=\(creds.email)", logger: .auth)
                await MainActor.run { store.clearLocalAuth() }
            } catch {
                AppLog.fail("Auth", "Đăng nhập Face ID", error: error, logger: .auth)
                await MainActor.run { errorMessage = error.localizedDescription }
            }
            await MainActor.run { isFaceIdLoading = false }
        }
    }

    private func triggerFaceIdOnAppear() async {
        // Small delay so the view finishes rendering before the system prompt appears
        try? await Task.sleep(nanoseconds: 400_000_000)
        await MainActor.run { handleFaceIdLogin() }
    }
}

// MARK: - Localization

private struct LoginStrings {
    let subtitle: String
    let heading: String
    let passwordLabel: String
    let forgotPassword: String
    let submit: String
    let loading: String
    let noAccount: String
    let register: String

    let faceIdButton: String
    let errorEmailNotConfirmed: String
    let errorInvalidCredentials: String

    static func forLang(_ lang: String) -> LoginStrings {
        lang == "en"
        ? LoginStrings(
            subtitle: "Smart expense tracking",
            heading: "Sign in",
            passwordLabel: "Password",
            forgotPassword: "Forgot password?",
            submit: "Sign in",
            loading: "Signing in...",
            noAccount: "Don't have an account?",
            register: "Sign up",
            faceIdButton: "Sign in with Face ID",
            errorEmailNotConfirmed: "Your email address has not been verified yet. Please check your inbox and click the confirmation link to activate your account.",
            errorInvalidCredentials: "Incorrect email or password."
          )
        : LoginStrings(
            subtitle: "Quản lý thu chi thông minh",
            heading: "Đăng nhập",
            passwordLabel: "Mật khẩu",
            forgotPassword: "Quên mật khẩu?",
            submit: "Đăng nhập",
            loading: "Đang đăng nhập...",
            noAccount: "Chưa có tài khoản?",
            register: "Đăng ký",
            faceIdButton: "Đăng nhập bằng Face ID",
            errorEmailNotConfirmed: "Email của bạn chưa được xác minh. Vui lòng kiểm tra hộp thư và nhấn vào link xác nhận để kích hoạt tài khoản.",
            errorInvalidCredentials: "Sai tài khoản hoặc mật khẩu."
          )
    }
}

// MARK: - Language toggle pill (shared across auth screens)

struct LangToggle: View {
    @AppStorage("appLanguage") private var language: String = "vi"

    var body: some View {
        HStack(spacing: 2) {
            pill("vi", "🇻🇳", "VI")
            pill("en", "🇺🇸", "EN")
        }
        .padding(3)
        .background(Color.appSlate200, in: Capsule())
    }

    private func pill(_ code: String, _ flag: String, _ label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.25)) { language = code }
        } label: {
            Text("\(flag) \(label)")
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(language == code ? Color.appIndigo : Color.clear, in: Capsule())
                .foregroundColor(language == code ? .white : Color.appSlate600)
        }
    }
}
