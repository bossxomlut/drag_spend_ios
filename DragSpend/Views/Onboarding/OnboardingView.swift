import SwiftUI

struct OnboardingView: View {
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    // Track local selection before committing
    @State private var selectedLanguage: String = "vi"
    @State private var currentPage: Int = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "chart.line.downtrend.xyaxis",
            titleVi: "Chào mừng đến với\nDrag Spend",
            titleEn: "Welcome to\nDrag Spend",
            subtitleVi: "Quản lý thu chi thông minh,\nnhanh chóng và trực quan.",
            subtitleEn: "Smart, fast and intuitive\nfinancial management."
        ),
        OnboardingPage(
            icon: "creditcard.fill",
            titleVi: "Thẻ chi tiêu linh hoạt",
            titleEn: "Flexible Spending Cards",
            subtitleVi: "Tạo thẻ theo từng mục tiêu,\nthêm nhanh giao dịch mỗi ngày.",
            subtitleEn: "Create cards for each goal\nand log daily transactions instantly."
        ),
        OnboardingPage(
            icon: "chart.bar.fill",
            titleVi: "Báo cáo chi tiết",
            titleEn: "Detailed Reports",
            subtitleVi: "Xem thống kê theo tháng,\nnắm rõ thói quen chi tiêu của bạn.",
            subtitleEn: "View monthly stats and\nunderstand your spending habits."
        ),
    ]

    var isVi: Bool { selectedLanguage == "vi" }

    var body: some View {
        ZStack {
            Color.appSlate50.ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Page content ──────────────────────────────
                TabView(selection: $currentPage) {
                    ForEach(pages.indices, id: \.self) { index in
                        pageView(pages[index])
                            .tag(index)
                    }

                    // Language pick page (last)
                    languagePickerPage
                        .tag(pages.count)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentPage)

                // ── Dots ──────────────────────────────────────
                HStack(spacing: 7) {
                    ForEach(0...pages.count, id: \.self) { i in
                        Capsule()
                            .fill(currentPage == i ? Color.appIndigo : Color.appSlate200)
                            .frame(width: currentPage == i ? 20 : 7, height: 7)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }
                .padding(.top, 8)

                // ── Action buttons ────────────────────────────
                VStack(spacing: 12) {
                    if currentPage < pages.count {
                        Button {
                            withAnimation { currentPage += 1 }
                        } label: {
                            HStack {
                                Text(isVi ? "Tiếp theo" : "Next")
                                    .font(.system(size: 16, weight: .semibold))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.appIndigo, in: RoundedRectangle(cornerRadius: 14))
                        }

                        if currentPage == 0 {
                            Button {
                                appLanguage = selectedLanguage
                                hasCompletedOnboarding = true
                            } label: {
                                Text(isVi ? "Bỏ qua" : "Skip")
                                    .font(.system(size: 15))
                                    .foregroundColor(Color.appSlate400)
                            }
                        }
                    } else {
                        Button {
                            appLanguage = selectedLanguage
                            hasCompletedOnboarding = true
                        } label: {
                            Text(isVi ? "Bắt đầu" : "Get Started")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.appIndigo, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 24)
                .padding(.bottom, 48)
            }
        }
        .onAppear { selectedLanguage = appLanguage }
    }

    // MARK: - Feature page

    private func pageView(_ page: OnboardingPage) -> some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.appIndigo.opacity(0.1))
                    .frame(width: 120, height: 120)
                Image(systemName: page.icon)
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundColor(Color.appIndigo)
            }

            VStack(spacing: 12) {
                Text(isVi ? page.titleVi : page.titleEn)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(Color.appSlate800)
                    .multilineTextAlignment(.center)

                Text(isVi ? page.subtitleVi : page.subtitleEn)
                    .font(.system(size: 16))
                    .foregroundColor(Color.appSlate400)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
    }

    // MARK: - Language picker page

    private var languagePickerPage: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.appIndigo.opacity(0.1))
                    .frame(width: 120, height: 120)
                Image(systemName: "globe")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundColor(Color.appIndigo)
            }

            VStack(spacing: 12) {
                Text(isVi ? "Chọn ngôn ngữ" : "Choose Language")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(Color.appSlate800)

                Text(isVi ? "Bạn có thể thay đổi sau trong Cài đặt." : "You can change this later in Settings.")
                    .font(.system(size: 16))
                    .foregroundColor(Color.appSlate400)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)

            VStack(spacing: 12) {
                languageOption(code: "vi", flag: "🇻🇳", name: "Tiếng Việt", subtitle: "Vietnamese")
                languageOption(code: "en", flag: "🇬🇧", name: "English", subtitle: "Tiếng Anh")
            }
            .padding(.horizontal, 28)

            Spacer()
            Spacer()
        }
    }

    private func languageOption(code: String, flag: String, name: String, subtitle: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.25)) {
                selectedLanguage = code
            }
        } label: {
            HStack(spacing: 14) {
                Text(flag)
                    .font(.system(size: 32))

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color.appSlate800)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(Color.appSlate400)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(selectedLanguage == code ? Color.appIndigo : Color.appSlate200, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if selectedLanguage == code {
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
                    .fill(selectedLanguage == code ? Color.appIndigo.opacity(0.06) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(selectedLanguage == code ? Color.appIndigo.opacity(0.4) : Color.clear, lineWidth: 1.5)
                    )
            )
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Data model

private struct OnboardingPage {
    let icon: String
    let titleVi: String
    let titleEn: String
    let subtitleVi: String
    let subtitleEn: String
}
