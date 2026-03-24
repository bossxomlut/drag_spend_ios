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
        // Apply theme immediately without delay for faster startup
        DispatchQueue.main.async {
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
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasSelectedLanguage") private var hasSelectedLanguage: Bool = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("appLanguage") private var appLanguage: String = "vi"

    @State private var showSecurityOverlay: Bool = false

    private var appLocale: Locale {
        appLanguage == "en" ? Locale(identifier: "en") : Locale(identifier: "vi_VN")
    }

    @ViewBuilder
    private var destination: some View {
        switch route {
        case .firstLaunchLanguage:
            FirstLaunchLanguageView()
                .environment(\.locale, appLocale)
                .transition(.opacity)
        case .onboarding:
            OnboardingView()
                .environment(\.locale, appLocale)
                .transition(.opacity)
        case .splash:
            SplashView()
                .transition(.opacity)
        case .accountDeleted(let deletedAt):
            AccountDeletedView(deletedAt: deletedAt)
                .transition(.opacity)
        case .languageSetup:
            LanguageSetupView()
                .transition(.opacity)
        case .dashboard:
            DashboardView()
                .transition(.opacity)
        case .login:
            LoginView()
                .transition(.opacity)
        }
    }

    private enum Route: Equatable, Hashable {
        case firstLaunchLanguage
        case onboarding
        case splash
        case accountDeleted(Date)
        case languageSetup
        case dashboard
        case login
    }

    private var route: Route {
        if !hasSelectedLanguage                                      { return .firstLaunchLanguage }
        if !hasCompletedOnboarding                                   { return .onboarding }
        // 1. Resolving the very first session (cold-start) — stay on splash
        if store.isCheckingAuth                                      { return .splash }
        if !store.hasCompletedInitialCheck                           { return .splash }
        // 2. After login/register, profile check in progress — stay on login screen,
        //    never flash dashboard (handles both normal accounts and soft-deleted accounts)
        if store.isAuthenticated && store.isCheckingAccountStatus    { return .login }
        // 2b. Existing session but local re-auth required (Face ID / password gate on every open)
        if store.isAuthenticated && store.requiresLocalAuth          { return .login }
        // 3. Soft-deleted account — show blocked screen
        if let d = store.pendingDeletionDate,
           !store.isAuthenticated                                     { return .accountDeleted(d) }
        // 4. Fully authenticated
        if store.isAuthenticated {
            if store.needsLanguageSetup                              { return .languageSetup }
            return .dashboard
        }
        return .login
    }

    var body: some View {
        ZStack {
            destination

            // Security overlay when app goes to background
            if showSecurityOverlay {
                SecurityOverlayView()
                    .transition(.opacity)
                    .zIndex(999)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: route)
        .animation(.easeInOut(duration: 0.15), value: showSecurityOverlay)
        .onChange(of: scenePhase) { newPhase in
            switch newPhase {
            case .active:
                // App came to foreground - hide overlay
                showSecurityOverlay = false
            case .inactive, .background:
                // App going to background - show overlay to hide sensitive content
                showSecurityOverlay = true
            @unknown default:
                break
            }
        }
    }
}

private struct SplashView: View {
    @State private var pulsing = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0f172a"), Color(hex: "#1e293b")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.appIndigo)
                        .frame(width: 72, height: 72)
                        .scaleEffect(pulsing ? 1.06 : 1.0)
                        .opacity(pulsing ? 0.85 : 1.0)
                    Image(systemName: "chart.line.downtrend.xyaxis")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text("Drag Spend")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(Color.appSlate400)
                    .scaleEffect(0.85)
                    .padding(.top, 8)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
    }
}

// MARK: - Security Overlay
private struct SecurityOverlayView: View {
    var body: some View {
        ZStack {
            // Blur background
            Color(hex: "#0f172a")
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.appIndigo)
                        .frame(width: 72, height: 72)

                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text("Drag Spend")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)

                Text(LocalizedStringKey("Nội dung đã được ẩn"))
                    .font(.system(size: 14))
                    .foregroundColor(Color.appSlate400)
            }
        }
    }
}
