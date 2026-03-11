import SwiftUI
import Supabase

struct DashboardView: View {
    @EnvironmentObject var store: AppStore
    @State private var activeTab: DashboardTab = .day

    enum DashboardTab: CaseIterable {
        case day, month, report, cards

        var title: String {
            switch self {
            case .day: return "Hôm nay"
            case .month: return "Tháng"
            case .report: return "Báo cáo"
            case .cards: return "Thẻ"
            }
        }

        var systemImage: String {
            switch self {
            case .day: return "calendar.day.timeline.left"
            case .month: return "calendar"
            case .report: return "chart.bar.fill"
            case .cards: return "rectangle.stack.fill"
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
                case .cards:
                    CardPanelView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            // ── Bottom tab bar ───────────────────────────────────────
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
            .background(Color.white)
        }
        .background(Color.appSlate50)
    }
}
