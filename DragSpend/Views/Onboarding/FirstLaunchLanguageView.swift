import SwiftUI

/// Màn hình chọn ngôn ngữ lần đầu mở app — trước cả onboarding.
struct FirstLaunchLanguageView: View {
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    @AppStorage("hasSelectedLanguage") private var hasSelectedLanguage: Bool = false
    @State private var selected: String = "vi"

    private var isVi: Bool { selected == "vi" }

    private let options: [(code: String, flag: String, name: String, subtitle: String)] = [
        ("vi", "🇻🇳", "Tiếng Việt", "Vietnamese"),
        ("en", "🇺🇸", "English", "Tiếng Anh"),
    ]

    var body: some View {
        ZStack {
            Color.appSlate50.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Icon
                ZStack {
                    Circle()
                        .fill(Color.appIndigo.opacity(0.1))
                        .frame(width: 100, height: 100)
                    Image(systemName: "globe")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundColor(Color.appIndigo)
                }

                Spacer().frame(height: 28)

                // Title
                VStack(spacing: 8) {
                    Text("Chọn ngôn ngữ\nChoose Language")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Color.appSlate800)
                        .multilineTextAlignment(.center)

                    Text("Bạn có thể thay đổi sau trong Cài đặt.\nYou can change this later in Settings.")
                        .font(.system(size: 15))
                        .foregroundColor(Color.appSlate400)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.horizontal, 32)

                Spacer().frame(height: 36)

                // Options
                VStack(spacing: 12) {
                    ForEach(options, id: \.code) { option in
                        languageRow(option)
                    }
                }
                .padding(.horizontal, 28)

                Spacer()

                // Continue button
                Button {
                    appLanguage = selected
                    hasSelectedLanguage = true
                } label: {
                    Text(isVi ? "Tiếp tục" : "Continue")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.appIndigo, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 48)
            }
        }
        .onAppear { selected = appLanguage }
    }

    private func languageRow(_ option: (code: String, flag: String, name: String, subtitle: String)) -> some View {
        Button {
            withAnimation(.spring(response: 0.25)) { selected = option.code }
        } label: {
            HStack(spacing: 14) {
                Text(option.flag)
                    .font(.system(size: 32))

                VStack(alignment: .leading, spacing: 2) {
                    Text(option.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color.appSlate800)
                    Text(option.subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(Color.appSlate400)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(selected == option.code ? Color.appIndigo : Color.appSlate200, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if selected == option.code {
                        Circle()
                            .fill(Color.appIndigo)
                            .frame(width: 13, height: 13)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(selected == option.code ? Color.appIndigo.opacity(0.1) : Color.appSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(selected == option.code ? Color.appIndigo.opacity(0.4) : Color.clear, lineWidth: 1.5)
                    )
            )
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}
