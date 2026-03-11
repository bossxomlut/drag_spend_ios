import SwiftUI
import Supabase

struct DashboardHeader: View {
    @EnvironmentObject var store: AppStore
    @Binding var activeTab: DashboardView.DashboardTab
    @State private var showLogoutAlert = false

    var body: some View {
        HStack(spacing: 12) {
            // Logo
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.appIndigo)
                        .frame(width: 30, height: 30)
                    Image(systemName: "chart.line.downtrend.xyaxis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text("Drag Spend")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color.appSlate800)
            }

            Spacer()

            // Date chip (shows selected date in day mode)
            if activeTab == .day {
                let isToday = DateUtils.isToday(store.selectedDate)
                Button {
                    store.selectedDate = DateUtils.todayString()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption)
                        Text(isToday ? "Hôm nay" : DateUtils.displayShortDate(store.selectedDate))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isToday ? Color.appIndigo.opacity(0.1) : Color.appSlate100)
                    .foregroundColor(isToday ? Color.appIndigo : Color.appSlate600)
                    .clipShape(Capsule())
                }
            }

            // Logout
            Button {
                showLogoutAlert = true
            } label: {
                Image(systemName: "person.circle")
                    .font(.system(size: 20))
                    .foregroundColor(Color.appSlate400)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .alert("Đăng xuất", isPresented: $showLogoutAlert) {
            Button("Đăng xuất", role: .destructive) {
                Task { try? await supabase.auth.signOut() }
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Bạn có chắc muốn đăng xuất?")
        }
    }
}
