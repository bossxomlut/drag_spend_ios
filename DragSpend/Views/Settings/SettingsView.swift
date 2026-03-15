import SwiftUI
import Supabase
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    // Theme
    @AppStorage("appTheme") private var appTheme: String = "system"
    // Language
    @AppStorage("appLanguage") private var appLanguage: String = "vi"
    // Reminder
    @AppStorage("reminderEnabled") private var reminderEnabled: Bool = false
    @AppStorage("reminderHour") private var reminderHour: Int = 21
    @AppStorage("reminderMinute") private var reminderMinute: Int = 0
    // Face ID
    @AppStorage("faceIdEnabled") private var faceIdEnabled: Bool = false

    @State private var userName: String = ""
    @State private var userEmail: String = ""
    @State private var isEditingName: Bool = false
    @State private var newName: String = ""
    @State private var isSavingName: Bool = false

    @State private var reminderTime: Date = Calendar.current.date(from: DateComponents(hour: 21, minute: 0)) ?? Date()
    @State private var notifPermission: Bool = false

    @State private var showLogoutAlert = false
    @State private var showDeleteAlert = false
    @State private var isDeletingAccount = false
    @State private var showToast = false
    @State private var toastMessage = ""

    private let themes: [(String, String, String)] = [
        ("system", "Theo hệ thống", "circle.lefthalf.filled"),
        ("light",  "Sáng",          "sun.max"),
        ("dark",   "Tối",           "moon"),
    ]

    private let languages: [(String, String)] = [
        ("vi", "Tiếng Việt"),
        ("en", "English"),
    ]

    var body: some View {
        NavigationStack {
            List {
                // ── 1. User info ────────────────────────────────
                Section {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.appIndigo.opacity(0.12))
                                .frame(width: 52, height: 52)
                            Text(String(userName.prefix(1)).uppercased().isEmpty ? "?" : String(userName.prefix(1)).uppercased())
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(Color.appIndigo)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            if isEditingName {
                                HStack {
                                    TextField("Tên hiển thị", text: $newName)
                                        .font(.system(size: 15, weight: .semibold))
                                    Button {
                                        Task { await saveName() }
                                    } label: {
                                        if isSavingName {
                                            ProgressView().scaleEffect(0.8)
                                        } else {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(Color.appIndigo)
                                        }
                                    }
                                    .disabled(isSavingName)
                                    Button {
                                        isEditingName = false
                                    } label: {
                                        Image(systemName: "xmark.circle")
                                            .foregroundColor(Color.appSlate400)
                                    }
                                }
                            } else {
                                HStack(spacing: 6) {
                                    Text(userName.isEmpty ? "Chưa có tên" : userName)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(Color.appSlate800)
                                    Button {
                                        newName = userName
                                        isEditingName = true
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.system(size: 12))
                                            .foregroundColor(Color.appSlate400)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Text(userEmail)
                                .font(.caption)
                                .foregroundColor(Color.appSlate400)
                        }
                    }
                    .padding(.vertical, 4)
                } header: { Text("Tài khoản") }

                // ── 2. Theme ────────────────────────────────────
                Section {
                    ForEach(themes, id: \.0) { (value, label, icon) in
                        Button {
                            appTheme = value
                            applyTheme()
                        } label: {
                            HStack {
                                Image(systemName: icon)
                                    .font(.system(size: 15))
                                    .foregroundColor(Color.appIndigo)
                                    .frame(width: 28)
                                Text(label)
                                    .foregroundColor(Color.appSlate800)
                                Spacer()
                                if appTheme == value {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Color.appIndigo)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: { Text("Giao diện") }

                // ── 3. Language ─────────────────────────────────
                Section {
                    ForEach(languages, id: \.0) { (value, label) in
                        Button {
                            appLanguage = value
                        } label: {
                            HStack {
                                Text(value == "vi" ? "🇻🇳" : "🇬🇧")
                                    .frame(width: 28)
                                Text(label)
                                    .foregroundColor(Color.appSlate800)
                                Spacer()
                                if appLanguage == value {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Color.appIndigo)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    HStack {
                        Image(systemName: "info.circle")
                            .font(.system(size: 12))
                            .foregroundColor(Color.appSlate400)
                        Text("Một số nội dung cần khởi động lại ứng dụng để áp dụng ngôn ngữ mới.")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
                    }
                } header: { Text("Ngôn ngữ") }

                // ── 4. Reminder ─────────────────────────────────
                Section {
                    Toggle("Nhắc nhập dữ liệu", isOn: $reminderEnabled)
                        .tint(Color.appIndigo)
                        .onChange(of: reminderEnabled) { enabled in
                            if enabled {
                                Task { await requestNotifPermission() }
                            } else {
                                cancelReminder()
                            }
                        }

                    if reminderEnabled && notifPermission {
                        DatePicker(
                            "Giờ nhắc",
                            selection: $reminderTime,
                            displayedComponents: .hourAndMinute
                        )
                        .environment(\.locale, DateUtils.appLocale)
                        .onChange(of: reminderTime) { time in
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
                            reminderHour = comps.hour ?? 21
                            reminderMinute = comps.minute ?? 0
                            scheduleReminder()
                        }
                    }

                    if reminderEnabled && !notifPermission {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "bell.slash")
                                    .foregroundColor(.orange)
                                Text("Cấp quyền thông báo trong Cài đặt")
                                    .font(.system(size: 13))
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                } header: { Text("Nhắc nhở") }

                // ── 5. Security ─────────────────────────────────────────────
                if BiometricAuthService.shared.isAvailable {
                    Section {
                        Toggle(isOn: $faceIdEnabled) {
                            HStack(spacing: 10) {
                                Image(systemName: BiometricAuthService.shared.biometryType == .faceID ? "faceid" : "touchid")
                                    .font(.system(size: 15))
                                    .foregroundColor(Color.appIndigo)
                                    .frame(width: 28)
                                Text(BiometricAuthService.shared.biometryType == .faceID
                                     ? "Đăng nhập bằng Face ID"
                                     : "Đăng nhập bằng Touch ID")
                                    .foregroundColor(Color.appSlate800)
                            }
                        }
                        .tint(Color.appIndigo)
                        .onChange(of: faceIdEnabled) { enabled in
                            if !enabled { KeychainHelper.deleteCredentials() }
                        }
                    } header: { Text("Bảo mật") }
                }

                // ── 6. Logout ─────────────────────────────────────────────
                Section {
                    Button {
                        showLogoutAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .foregroundColor(.orange)
                                .frame(width: 28)
                            Text("Đăng xuất")
                                .foregroundColor(.orange)
                        }
                    }
                    .buttonStyle(.plain)
                }

                // ── 6. Delete account ───────────────────────────
                Section {
                    Button {
                        showDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                                .frame(width: 28)
                            if isDeletingAccount {
                                ProgressView()
                            } else {
                                Text("Xóa tài khoản")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isDeletingAccount)

                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 12))
                            .foregroundColor(Color.appSlate400)
                        Text("Xóa tài khoản sẽ xóa vĩnh viễn toàn bộ dữ liệu của bạn.")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
                    }
                }

                // ── Debug: Test Notification ────────────────────
                #if DEBUG
                Section {
                    Button {
                        sendTestNotification()
                    } label: {
                        HStack {
                            Image(systemName: "bell.badge")
                                .foregroundColor(.purple)
                                .frame(width: 28)
                            Text("Gửi thông báo thử ngay")
                                .foregroundColor(.purple)
                        }
                    }
                    .buttonStyle(.plain)
                } header: { Text("Debug") }
                #endif

                // Version footer
                Section {
                    HStack {
                        Spacer()
                        Text("Drag Spend · v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                            .font(.caption)
                            .foregroundColor(Color.appSlate400)
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.appIndigo)
                }
            }
            .onAppear { Task { await loadProfile() } }
            .overlay(alignment: .bottom) {
                if showToast {
                    Text(toastMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.75), in: Capsule())
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: showToast)
            .alert("Đăng xuất", isPresented: $showLogoutAlert) {
                Button("Đăng xuất", role: .destructive) {
                    Task {
                        KeychainHelper.deleteCredentials()
                        faceIdEnabled = false
                        try? await supabase.auth.signOut()
                        dismiss()
                    }
                }
                Button("Hủy", role: .cancel) {}
            } message: {
                Text("Bạn có chắc muốn đăng xuất không?")
            }
            .alert("Xoá tài khoản", isPresented: $showDeleteAlert) {
                Button("Xoá tài khoản của tôi", role: .destructive) {
                    Task { await deleteAccount() }
                }
                Button("Hủy", role: .cancel) {}
            } message: {
                Text("Tài khoản của bạn sẽ bị đánh dấu chờ xoá. Toàn bộ dữ liệu sẽ bị xoá vĩnh viễn sau 30 ngày.\n\nNếu bạn thay đổi ý định, hãy liên hệ bossxomlut@gmail.com trong vòng 30 ngày để khôi phục.")
            }
        }
    }

    // MARK: - Actions

    private func loadProfile() async {
        guard let user = try? await supabase.auth.user() else { return }
        userEmail = user.email ?? ""
        // Name from metadata or profiles table
        if let name = user.userMetadata["name"]?.stringValue, !name.isEmpty {
            userName = name
        } else if let profile = try? await supabase
            .from("profiles")
            .select()
            .eq("id", value: user.id.uuidString)
            .single()
            .execute()
            .value as Profile {
            userName = profile.name ?? ""
        }

        // Restore reminder time from saved hour/minute
        let comps = DateComponents(hour: reminderHour, minute: reminderMinute)
        reminderTime = Calendar.current.date(from: comps) ?? reminderTime

        // Check notification permission
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notifPermission = settings.authorizationStatus == .authorized
    }

    private func saveName() async {
        guard !newName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isSavingName = true
        guard let user = try? await supabase.auth.user() else { isSavingName = false; return }
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        _ = try? await supabase
            .from("profiles")
            .upsert(["id": user.id.uuidString, "name": trimmed], onConflict: "id")
            .execute()
        userName = trimmed
        isEditingName = false
        isSavingName = false
    }

    private func applyTheme() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.windows.forEach { window in
            switch appTheme {
            case "light": window.overrideUserInterfaceStyle = .light
            case "dark":  window.overrideUserInterfaceStyle = .dark
            default:      window.overrideUserInterfaceStyle = .unspecified
            }
        }
    }

    private func requestNotifPermission() async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        notifPermission = granted
        if granted { scheduleReminder() }
        else { reminderEnabled = false }
    }

    private func scheduleReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["drag_spend_daily"])

        var comps = DateComponents()
        comps.hour = reminderHour
        comps.minute = reminderMinute

        let content = UNMutableNotificationContent()
        content.title = "Drag Spend"
        content.body = L("Đừng quên ghi lại chi tiêu hôm nay nhé! 📝")
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "drag_spend_daily", content: content, trigger: trigger)
        center.add(request)
    }

    private func cancelReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["drag_spend_daily"])
    }

    #if DEBUG
    private func sendTestNotification() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Drag Spend"
            content.body = L("Đừng quên ghi lại chi tiêu hôm nay nhé! 📝")
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
            let request = UNNotificationRequest(identifier: "drag_spend_test_\(Date().timeIntervalSince1970)", content: content, trigger: trigger)
            center.add(request) { _ in
                DispatchQueue.main.async {
                    showToastMessage("Thông báo sẽ xuất hiện sau 3 giây ⏱️")
                }
            }
        }
    }

    private func showToastMessage(_ message: String) {
        toastMessage = message
        withAnimation { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { showToast = false }
        }
    }
    #endif

    private func deleteAccount() async {
        isDeletingAccount = true
        guard let user = try? await supabase.auth.user() else {
            isDeletingAccount = false
            return
        }

        let now = Date()
        let iso = ISO8601DateFormatter().string(from: now)
        _ = try? await supabase
            .from("profiles")
            .update(["deleted_at": iso])
            .eq("id", value: user.id.uuidString)
            .execute()

        store.pendingDeletionDate = now
        cancelReminder()
        try? await supabase.auth.signOut()
        isDeletingAccount = false
        dismiss()
    }
}
