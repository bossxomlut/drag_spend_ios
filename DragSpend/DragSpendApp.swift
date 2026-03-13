import SwiftUI

@main
struct DragSpendApp: App {
    @StateObject private var store = AppStore.shared
    @AppStorage("appTheme") private var appTheme: String = "system"
    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    private var appLocale: Locale {
        appLanguage == "en" ? Locale(identifier: "en") : Locale(identifier: "vi_VN")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.locale, appLocale)
                .onAppear {
                    store.startAuthListener()
                    applyTheme(appTheme)
                }
        }
    }

    private func applyTheme(_ theme: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
            scene.windows.forEach { window in
                switch theme {
                case "light": window.overrideUserInterfaceStyle = .light
                case "dark":  window.overrideUserInterfaceStyle = .dark
                default:      window.overrideUserInterfaceStyle = .unspecified
                }
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage("hasSelectedLanguage") private var hasSelectedLanguage: Bool = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    private var appLocale: Locale {
        appLanguage == "en" ? Locale(identifier: "en") : Locale(identifier: "vi_VN")
    }

    @ViewBuilder
    private var destination: some View {
        switch route {
        case .firstLaunchLanguage:
            FirstLaunchLanguageView().environment(\.locale, appLocale)
        case .onboarding:
            OnboardingView().environment(\.locale, appLocale)
        case .splash:
            SplashView()
        case .accountDeleted(let deletedAt):
            AccountDeletedView(deletedAt: deletedAt)
        case .languageSetup:
            LanguageSetupView()
        case .dashboard:
            DashboardView()
        case .login:
            LoginView()
        }
    }

    private enum Route: Equatable {
        case firstLaunchLanguage
        case onboarding
        case splash
        case accountDeleted(Date)
        case languageSetup
        case dashboard
        case login
    }

    private var route: Route {
        if !hasSelectedLanguage            { return .firstLaunchLanguage }
        if !hasCompletedOnboarding         { return .onboarding }
        if store.isCheckingAuth            { return .splash }
        if store.isCheckingAccountStatus   { return .login }
        if let d = store.pendingDeletionDate,
           !store.isAuthenticated          { return .accountDeleted(d) }
        if store.isAuthenticated {
            if store.needsLanguageSetup    { return .languageSetup }
            return .dashboard
        }
        return .login
    }

    var body: some View {
        destination
            .animation(.easeInOut(duration: 0.4), value: hasCompletedOnboarding)
            .animation(.easeInOut(duration: 0.3), value: store.isCheckingAuth)
            .animation(.easeInOut(duration: 0.3), value: store.isAuthenticated)
    }
}

private struct SplashView: View {
    var body: some View {
        ZStack {
            Color.appSlate50.ignoresSafeArea()
            VStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.appIndigo)
                        .frame(width: 64, height: 64)
                    Image(systemName: "chart.line.downtrend.xyaxis")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text("Drag Spend")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Color.appSlate800)
            }
        }
    }
}
