import SwiftUI

@main
struct DragSpendApp: App {
    @StateObject private var store = AppStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onAppear {
                    store.startAuthListener()
                }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Group {
            if store.isCheckingAuth {
                SplashView()
            } else if store.isAuthenticated {
                DashboardView()
            } else {
                LoginView()
            }
        }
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
