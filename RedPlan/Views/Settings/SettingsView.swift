import SwiftUI

/// Cài đặt RedPlan:
/// - Tự động chèn giờ xem trận MU & tự dời công việc tránh trùng lịch
/// - Cấu hình thông báo trước giờ bóng lăn / bàn thắng trực tiếp / thử thông báo
/// - Đồng bộ Apple Calendar (Lịch iPhone) & chế độ mô phỏng trận trực tiếp
public struct SettingsView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel
    @ObservedObject private var notifications = NotificationManager.shared
    @ObservedObject private var calendarSync = CalendarSyncManager.shared

    @State private var draft: ScheduleSettings
    @State private var testNotificationSent = false
    @State private var isSyncingCal = false

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
        _draft = State(initialValue: viewModel.settings)
    }

    public var body: some View {
        NavigationStack {
            Form {
                // Brand card
                Section {
                    HStack(spacing: 14) {
                        Image("BrandLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .stroke(RedPlanTheme.redPrimary.opacity(0.6), lineWidth: 1.2)
                            )
                        VStack(alignment: .leading, spacing: 4) {
                            Text("RedPlan")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                            Text("Phiên bản 1.2 • Dành riêng cho iPhone")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("Nhà sáng tạo: WASystem")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.primary)
                            Label("Chỉ đội Nam MU (Đã loại giải nữ)", systemImage: "checkmark.seal.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(RedPlanTheme.redPrimary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Auto-insert watch time & conflict avoidance
                Section("Tự động xếp giờ xem MU & Tránh đụng lịch") {
                    Toggle("Tự chèn giờ xem trận MU vào lịch", isOn: $draft.autoInsertMatchWatchTime)
                        .tint(RedPlanTheme.redPrimary)

                    Picker("Chuẩn bị trước giờ bóng lăn", selection: $draft.preMatchBufferMinutes) {
                        Text("0 phút").tag(0)
                        Text("10 phút").tag(10)
                        Text("15 phút").tag(15)
                        Text("30 phút").tag(30)
                    }

                    Picker("Thời lượng khung xem trận", selection: $draft.matchDurationMinutes) {
                        Text("105 phút").tag(105)
                        Text("120 phút (Khuyên dùng)").tag(120)
                        Text("135 phút").tag(135)
                        Text("150 phút").tag(150)
                    }

                    Toggle("Dự phòng thêm 25p hiệp phụ giải Cúp", isOn: $draft.extraTimeBufferForCups)
                        .tint(RedPlanTheme.redPrimary)

                    Toggle("Tự dời việc linh hoạt khi trùng giờ MU", isOn: $draft.autoShiftConflictingTasks)
                        .tint(RedPlanTheme.redPrimary)

                    Toggle("Tự tránh đụng trận bóng khác", isOn: $draft.avoidOtherMatchesAutomatically)
                        .tint(RedPlanTheme.redPrimary)

                    Stepper("Giờ bắt đầu trong ngày: \(draft.dayStartHour):00", value: $draft.dayStartHour, in: 5...11)
                    Stepper("Giờ kết thúc trong ngày: \(draft.dayEndHour):00", value: $draft.dayEndHour, in: 19...23)
                }

                // Notifications & Live Score Real-Time
                Section("Thông báo & Kết quả thời gian thực") {
                    HStack {
                        Text("Trạng thái thông báo")
                        Spacer()
                        Text(notificationStatusText)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(notifications.authorizationStatus == .authorized ? RedPlanTheme.emerald : RedPlanTheme.amber)
                    }

                    if notifications.authorizationStatus != .authorized {
                        Button("Cấp quyền thông báo trên iPhone") {
                            Task { await notifications.requestPermission() }
                        }
                        .foregroundColor(RedPlanTheme.redPrimary)
                    }

                    Picker("Nhắc trước trận MU", selection: $draft.notifyBeforeMatchMinutes) {
                        Text("Tắt").tag(0)
                        Text("Trước 5 phút").tag(5)
                        Text("Trước 10 phút").tag(10)
                        Text("Trước 15 phút").tag(15)
                        Text("Trước 30 phút").tag(30)
                        Text("Trước 1 giờ").tag(60)
                    }

                    Toggle("Thông báo đúng giờ khai cuộc", isOn: $draft.notifyAtKickoff)
                        .tint(RedPlanTheme.redPrimary)

                    Toggle("Thông báo ngay khi có bàn thắng", isOn: $draft.notifyOnLiveGoals)
                        .tint(RedPlanTheme.redPrimary)

                    Toggle("Thông báo tỷ số khi hết giờ", isOn: $draft.notifyOnFullTime)
                        .tint(RedPlanTheme.redPrimary)

                    Picker("Chu kỳ cập nhật trực tiếp", selection: $draft.livePollingIntervalSeconds) {
                        Text("Mỗi 15 giây").tag(15)
                        Text("Mỗi 20 giây").tag(20)
                        Text("Mỗi 30 giây").tag(30)
                        Text("Mỗi 60 giây").tag(60)
                    }

                    Button {
                        Task {
                            await notifications.sendTestNotification()
                            testNotificationSent = true
                        }
                    } label: {
                        Label(
                            testNotificationSent ? "Đã gửi thông báo thử (chờ 3 giây...)" : "Gửi thông báo thử ngay",
                            systemImage: "bell.badge.fill"
                        )
                        .foregroundColor(RedPlanTheme.redPrimary)
                    }
                }

                // Apple Calendar Sync
                Section("Tích hợp Lịch iPhone (Apple Calendar)") {
                    Toggle("Tự động đồng bộ vào Lịch iPhone", isOn: $draft.syncWithAppleCalendar)
                        .tint(RedPlanTheme.redPrimary)

                    Button {
                        isSyncingCal = true
                        Task {
                            _ = await viewModel.syncNowWithAppleCalendar()
                            isSyncingCal = false
                        }
                    } label: {
                        HStack {
                            Label("Đồng bộ Lịch iPhone ngay", systemImage: "calendar.badge.plus")
                                .foregroundColor(RedPlanTheme.redPrimary)
                            Spacer()
                            if isSyncingCal { ProgressView() }
                        }
                    }
                    .disabled(isSyncingCal)

                    Text(calendarSync.lastSyncSummary)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Real-time demo mode & appearance
                Section("Giao diện & Kiểm thử Real-Time") {
                    Picker("Chế độ giao diện", selection: $draft.appearanceMode) {
                        Text("Tối (Mặc định)").tag(2)
                        Text("Sáng").tag(1)
                        Text("Theo iPhone").tag(0)
                    }

                    Toggle(isOn: $draft.enableLiveDemoMode) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mô phỏng trận MU đang đá trực tiếp")
                            Text("Bật để xem thử cập nhật tỷ số real-time & thông báo bàn thắng bất cứ lúc nào.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .tint(RedPlanTheme.redPrimary)
                }

                // About / Creator
                Section("Thông tin ứng dụng") {
                    HStack {
                        Text("Nhà sáng tạo")
                        Spacer()
                        Text("WASystem")
                            .fontWeight(.bold)
                            .foregroundColor(RedPlanTheme.redPrimary)
                    }
                    HStack {
                        Text("Nền tảng")
                        Spacer()
                        Text("iPhone (iOS 16+)")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Bản quyền")
                        Spacer()
                        Text("© 2026 WASystem")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.large)
            .onChange(of: draft) { updated in
                viewModel.updateSettings(updated)
            }
            .onAppear {
                draft = viewModel.settings
                Task { await notifications.refreshAuthorizationStatus() }
            }
        }
    }

    private var notificationStatusText: String {
        switch notifications.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return "Đã bật"
        case .denied: return "Đang tắt (Mở Cài đặt iPhone)"
        case .notDetermined: return "Chưa cấp quyền"
        @unknown default: return "Không xác định"
        }
    }
}
