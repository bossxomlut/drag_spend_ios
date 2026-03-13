import SwiftUI

struct AccountDeletedView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    let deletedAt: Date

    private var purgeDate: Date {
        Calendar.current.date(byAdding: .day, value: 30, to: deletedAt) ?? deletedAt
    }

    private var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: purgeDate).day ?? 0)
    }

    private var purgeDateString: String {
        let fmt = DateFormatter()
        fmt.dateStyle = .long
        fmt.timeStyle = .none
        fmt.locale = Locale(identifier: appLanguage == "en" ? "en_US" : "vi_VN")
        return fmt.string(from: purgeDate)
    }

    private var daysLeftLabel: String {
        appLanguage == "en" ? "\(daysLeft) days left" : "Còn \(daysLeft) ngày"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Logo
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.appIndigo)
                            .frame(width: 36, height: 36)
                        Image(systemName: "chart.line.downtrend.xyaxis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    Text("Drag Spend")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color.appSlate800)
                }
                .padding(.top, 60)
                .padding(.bottom, 40)

                VStack(spacing: 0) {
                    // Clock icon
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.1))
                            .frame(width: 72, height: 72)
                        Circle()
                            .strokeBorder(Color.orange.opacity(0.3), lineWidth: 2)
                            .frame(width: 72, height: 72)
                        Image(systemName: "clock")
                            .font(.system(size: 30))
                            .foregroundColor(.orange)
                    }
                    .padding(.bottom, 20)

                    Text("Tài khoản đang chờ xoá")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Color.appSlate800)
                        .padding(.bottom, 8)

                    Text("Tài khoản và toàn bộ dữ liệu của bạn sẽ bị xoá vĩnh viễn vào:")
                        .font(.system(size: 14))
                        .foregroundColor(Color.appSlate400)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 16)

                    // Purge date card
                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: "calendar.badge.minus")
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                            Text(purgeDateString)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.red)
                        }
                        Spacer()
                        Text(daysLeftLabel)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .padding(14)
                    .background(Color.red.opacity(0.05))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.2)))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 24)

                    // Recover section
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 13))
                                .foregroundColor(Color.appIndigo)
                            Text("Muốn lấy lại tài khoản?")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(Color.appIndigo)
                        }
                        Text("Nếu bạn thay đổi ý định, hãy liên hệ qua email trước ngày xoá. Chúng tôi sẽ khôi phục tài khoản cho bạn.")
                            .font(.system(size: 13))
                            .foregroundColor(Color(red: 0.25, green: 0.30, blue: 0.70))

                        HStack(spacing: 6) {
                            Image(systemName: "envelope")
                                .font(.system(size: 12))
                                .foregroundColor(Color.appIndigo)
                            Text("Liên hệ:")
                                .font(.system(size: 12))
                                .foregroundColor(Color.appIndigo)
                            Link("bossxomlut@gmail.com",
                                 destination: URL(string: "mailto:bossxomlut@gmail.com")!)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color.appIndigo)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color.appIndigo.opacity(0.06))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appIndigo.opacity(0.15)))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 20)

                    // Note
                    Text("Nếu bạn đăng nhập lại, tài khoản sẽ KHÔNG tự động được khôi phục. Bạn phải liên hệ qua email.")
                        .font(.system(size: 12))
                        .foregroundColor(Color.appSlate400)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 24)

                    // Back to login
                    Button {
                        store.pendingDeletionDate = nil
                    } label: {
                        Text("Quay về trang đăng nhập")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Color.appSlate50)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.appSlate800)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(24)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: .black.opacity(0.06), radius: 16, x: 0, y: 4)
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .background(Color.appSlate50.ignoresSafeArea())
    }
}
