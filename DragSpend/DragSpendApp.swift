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

    var body: some View {
        Group {
            if !hasSelectedLanguage {
                FirstLaunchLanguageView()
                    .environment(\.locale, appLocale)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .environment(\.locale, appLocale)
            } else if store.isCheckingAuth {
                SplashView()
            } else if store.isAuthenticated && store.needsLanguageSetup {
                LanguageSetupView()
            } else if store.isAuthenticated {
                DashboardView()
            } else {
                LoginView()
            }
        }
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
