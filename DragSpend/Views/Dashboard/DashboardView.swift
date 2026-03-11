import SwiftUI
import Supabase

struct DashboardView: View {
    @EnvironmentObject var store: AppStore
    @State private var activeTab: DashboardTab = .day
    @State private var isKeyboardVisible = false

    enum DashboardTab: CaseIterable {
        case day, month, report

        var title: String {
            switch self {
            case .day: return "Hôm nay"
            case .month: return "Tháng"
            case .report: return "Báo cáo"
            }
        }

        var systemImage: String {
            switch self {
            case .day: return "calendar.day.timeline.left"
            case .month: return "calendar"
            case .report: return "chart.bar.fill"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // ── Header ──────────────────────────────────────────────
            DashboardHeader(activeTab: $activeTab)

            Divider()

            // ── Content ─────────────────────────────────────────────
            Group {
                switch activeTab {
                case .day:
                    DayWithCardsView()
                case .month:
                    MonthlyCalendarView()
                        .onAppear {
                            Task { await store.loadMonthlyTransactions(for: store.viewMonth) }
                        }
                case .report:
                    ReportView()
                        .onAppear {
                            Task { await store.loadMonthlyTransactions(for: store.viewMonth) }
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // ── Bottom tab bar ───────────────────────────────────────
            if !isKeyboardVisible {
                Divider()

                HStack(spacing: 0) {
                    ForEach(DashboardTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                activeTab = tab
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: tab.systemImage)
                                    .font(.system(size: 20))
                                Text(tab.title)
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundColor(activeTab == tab ? Color.appIndigo : Color.appSlate400)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        }
                    }
                }
                .background(Color.appSurface)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(Color.appSlate50)
        .dismissKeyboardOnTap()
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(.easeInOut(duration: 0.2)) { isKeyboardVisible = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeInOut(duration: 0.2)) { isKeyboardVisible = false }
        }
    }
}
