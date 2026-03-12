import SwiftUI

struct LanguageSetupView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    @State private var selectedLanguage: String = "vi"
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var isVi: Bool { appLanguage == "vi" }

    private let options: [(code: String, flag: String, name: String, description: String)] = [
        ("vi", "🇻🇳", "Tiếng Việt", "Dữ liệu mẫu bằng tiếng Việt"),
        ("en", "🇺🇸", "English", "Sample data in English"),
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0f172a"), Color(hex: "#1e293b")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    Spacer().frame(height: 40)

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
                    }

                    // Card
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(isVi ? "Chọn ngôn ngữ" : "Choose your language")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(Color.appSlate800)
                            Text(isVi
                                 ? "Dữ liệu mẫu sẽ được tạo theo ngôn ngữ bạn chọn."
                                 : "Sample data will be created in the language you choose.")
                                .font(.subheadline)
                                .foregroundColor(Color.appSlate400)
                        }

                        // 2-column language grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(options, id: \.code) { option in
                                LanguageOptionCard(
                                    option: option,
                                    isSelected: selectedLanguage == option.code,
                                    action: { selectedLanguage = option.code }
                                )
                            }
                        }

                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }

                        // Continue button
                        Button(action: handleContinue) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)
                                }
                                Text(isLoading
                                     ? (isVi ? "Đang khởi tạo..." : "Setting up...")
                                     : (isVi ? "Tiếp tục" : "Continue"))
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.appIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(isLoading)
                        .opacity(isLoading ? 0.6 : 1)
                    }
                    .padding(24)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.15), radius: 30, x: 0, y: 10)
                    .padding(.horizontal, 20)

                    Spacer()
                }
            }
        }
        .onAppear {
            selectedLanguage = appLanguage
        }
    }

    private func handleContinue() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                appLanguage = selectedLanguage
                try await store.completeLanguageSetup(language: selectedLanguage)
            } catch {
                await MainActor.run {
                    errorMessage = isVi
                        ? "Có lỗi xảy ra, vui lòng thử lại."
                        : "An error occurred, please try again."
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - Language option card

private struct LanguageOptionCard: View {
    let option: (code: String, flag: String, name: String, description: String)
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 8) {
                    Text(option.flag)
                        .font(.system(size: 40))
                    Text(option.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(isSelected ? Color.appIndigo : Color.appSlate700)
                    Text(option.description)
                        .font(.system(size: 11))
                        .foregroundColor(Color.appSlate400)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isSelected ? Color.appIndigo.opacity(0.1) : Color.appSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? Color.appIndigo : Color.appSlate200, lineWidth: 2)
                        )
                )

                if isSelected {
                    ZStack {
                        Circle()
                            .fill(Color.appIndigo)
                            .frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding(8)
                }
            }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25), value: isSelected)
    }
}
