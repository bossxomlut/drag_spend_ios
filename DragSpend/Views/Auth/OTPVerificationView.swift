import SwiftUI

struct OTPVerificationView: View {
    let email: String
    @Binding var path: NavigationPath

    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    @State private var otp = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var secondsRemaining = 300
    @State private var isExpired = false
    @State private var timerToken = 0   // incrementing restarts the .task timer

    private var t: OTPStrings { .forLang(appLanguage) }
    private let otpLength = 6

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                ZStack {
                    Circle()
                        .fill(Color.appIndigo.opacity(0.12))
                        .frame(width: 72, height: 72)
                    Image(systemName: "envelope.badge")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(Color.appIndigo)
                }
                .padding(.top, 8)

                VStack(spacing: 8) {
                    Text(t.heading)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color.appSlate800)
                    (Text(t.descriptionPrefix + " ")
                     + Text(email).bold().foregroundColor(Color.appIndigo))
                        .font(.subheadline)
                        .foregroundColor(Color.appSlate500)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: 20) {
                    OTPBoxesField(otp: $otp, length: otpLength, isExpired: isExpired)

                    // Countdown timer
                    HStack(spacing: 6) {
                        Image(systemName: isExpired ? "clock.badge.xmark" : "clock")
                            .font(.subheadline)
                            .foregroundColor(timerColor)
                        Text(isExpired ? t.otpExpired : timerText)
                            .font(.subheadline.monospacedDigit())
                            .foregroundColor(timerColor)
                    }
                    .animation(.easeInOut(duration: 0.2), value: isExpired)

                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }

                    // Verify button
                    Button(action: handleVerify) {
                        HStack(spacing: 8) {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.9)
                            }
                            Text(isLoading ? t.verifying : t.verify)
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.appIndigo)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .disabled(isLoading || otp.count < otpLength || isExpired)
                    .opacity((isLoading || otp.count < otpLength || isExpired) ? 0.6 : 1)

                    // Resend button
                    Button(action: handleResend) {
                        Text(t.resend)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(isLoading ? Color.appSlate400 : Color.appIndigo)
                    }
                    .disabled(isLoading)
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
        .navigationBarBackButtonHidden(isLoading)
        // Countdown task — restarts whenever timerToken changes (on resend)
        .task(id: timerToken) {
            secondsRemaining = 300
            isExpired = false
            while secondsRemaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                secondsRemaining -= 1
            }
            isExpired = true
        }
    }

    // MARK: - Helpers

    private var timerText: String {
        String(format: "%d:%02d", secondsRemaining / 60, secondsRemaining % 60)
    }

    private var timerColor: Color {
        isExpired ? .red : (secondsRemaining <= 60 ? .orange : Color.appSlate500)
    }

    // MARK: - Actions

    private func handleVerify() {
        guard otp.count == otpLength, !isExpired else { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await supabase.auth.verifyOTP(email: email, token: otp, type: .email)
                await MainActor.run {
                    isLoading = false
                    path.append(ForgotPasswordRoute.resetPassword)
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func handleResend() {
        guard ForgotPasswordRateLimit.canRequest(email: email) else {
            errorMessage = appLanguage == "en"
                ? "Daily limit reached (5 requests). Try again tomorrow."
                : "Đã đạt giới hạn gửi trong ngày (5 lần). Thử lại vào ngày mai."
            return
        }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                try await supabase.auth.signInWithOTP(email: email, shouldCreateUser: false)
                ForgotPasswordRateLimit.record(email: email)
                await MainActor.run {
                    isLoading = false
                    otp = ""
                    timerToken += 1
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

// MARK: - OTP Boxes Input

struct OTPBoxesField: View {
    @Binding var otp: String
    let length: Int
    let isExpired: Bool

    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack {
            // Hidden text field captures keyboard input
            TextField("", text: $otp)
                .keyboardType(.numberPad)
                .focused($isFocused)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .onChange(of: otp) { newValue in
                    let filtered = String(newValue.filter(\.isNumber).prefix(length))
                    if filtered != newValue { otp = filtered }
                }

            HStack(spacing: 10) {
                ForEach(0..<length, id: \.self) { index in
                    OTPDigitBox(
                        digit: index < otp.count
                            ? String(otp[otp.index(otp.startIndex, offsetBy: index)])
                            : "",
                        isActive: index == otp.count && otp.count < length,
                        isFilled: index < otp.count,
                        isExpired: isExpired
                    )
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onAppear { isFocused = true }
    }
}

private struct OTPDigitBox: View {
    let digit: String
    let isActive: Bool
    let isFilled: Bool
    let isExpired: Bool

    var body: some View {
        Text(digit.isEmpty ? " " : digit)
            .font(.system(size: 22, weight: .bold, design: .monospaced))
            .foregroundColor(isExpired ? Color.appSlate400 : Color.appSlate800)
            .frame(width: 44, height: 52)
            .background(
                isExpired ? Color.appSlate100
                    : (isFilled ? Color.appIndigo.opacity(0.06) : Color.appSurface)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10).stroke(
                    isActive ? Color.appIndigo
                        : (isFilled ? Color.appIndigo.opacity(0.4) : Color.appSlate200),
                    lineWidth: isActive ? 2 : 1
                )
            )
    }
}

// MARK: - Localization

private struct OTPStrings {
    let navTitle: String
    let heading: String
    let descriptionPrefix: String
    let verify: String
    let verifying: String
    let resend: String
    let otpExpired: String

    static func forLang(_ lang: String) -> OTPStrings {
        lang == "en"
        ? OTPStrings(
            navTitle: "Enter OTP",
            heading: "Check your email",
            descriptionPrefix: "We sent a 6-digit code to",
            verify: "Verify",
            verifying: "Verifying...",
            resend: "Resend code",
            otpExpired: "Code expired — please resend"
          )
        : OTPStrings(
            navTitle: "Nhập mã OTP",
            heading: "Kiểm tra email của bạn",
            descriptionPrefix: "Chúng tôi đã gửi mã 6 chữ số đến",
            verify: "Xác nhận",
            verifying: "Đang xác nhận...",
            resend: "Gửi lại mã",
            otpExpired: "Mã đã hết hạn — vui lòng gửi lại"
          )
    }
}
