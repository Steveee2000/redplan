import Combine
import Foundation
import UserNotifications

/// Quản lý toàn bộ thông báo đẩy cục bộ trên iPhone:
/// - Nhắc trước giờ đá & đúng giờ bóng lăn của Manchester United
/// - Thông báo tỷ số trực tiếp khi có bàn thắng / nghỉ giữa hiệp / hết giờ
/// - Nhắc lịch công việc người dùng theo thời gian
@MainActor
public final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationManager()

    @Published public private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    public func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    @discardableResult
    public func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            await refreshAuthorizationStatus()
            return false
        }
    }

    // Hiển thị thông báo banner + âm thanh ngay cả khi người dùng đang mở RedPlan
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge, .list])
    }

    // MARK: - Sync Scheduled Notifications (tuân thủ giới hạn 64 thông báo pending của iOS)

    public func syncNotifications(
        tasks: [PlanTask],
        watchBlocks: [MatchWatchBlock],
        settings: ScheduleSettings
    ) async {
        await refreshAuthorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else { return }

        // Xóa thông báo lịch cũ do RedPlan tạo để lên lịch mới chính xác
        let pending = await center.pendingNotificationRequests()
        let oldIds = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("redplan-match-") || $0.hasPrefix("redplan-task-") }
        center.removePendingNotificationRequests(withIdentifiers: oldIds)

        let now = Date()
        var requests: [(fireDate: Date, request: UNNotificationRequest)] = []

        // 1. Lên lịch thông báo trận đấu Manchester United (ưu tiên cao nhất)
        let upcomingMatches = watchBlocks
            .map(\.match)
            .filter { $0.status == .scheduled && $0.kickoffDate > now }
            .sorted { $0.kickoffDate < $1.kickoffDate }

        let timeFmt = DateFormatter()
        timeFmt.locale = Locale(identifier: "vi_VN")
        timeFmt.dateFormat = "HH:mm"

        for match in upcomingMatches.prefix(12) {
            let kickoffStr = timeFmt.string(from: match.kickoffDate)

            // Thông báo trước giờ bóng lăn
            if settings.notifyBeforeMatchMinutes > 0 {
                let preDate = match.kickoffDate.addingTimeInterval(-TimeInterval(settings.notifyBeforeMatchMinutes * 60))
                if preDate > now {
                    let content = UNMutableNotificationContent()
                    content.title = "🔴 Sắp đá bóng (\(settings.notifyBeforeMatchMinutes) phút nữa)!"
                    content.subtitle = match.vietnameseCompetitionName
                    content.body = "\(match.matchTitle) khai cuộc lúc \(kickoffStr). RedPlan đã giữ sẵn khung giờ xem trận cho bạn!"
                    content.sound = .default
                    if #available(iOS 15.0, *) {
                        content.interruptionLevel = .timeSensitive
                    }
                    let req = makeRequest(id: "redplan-match-pre-\(match.id)", date: preDate, content: content)
                    requests.append((preDate, req))
                }
            }

            // Thông báo đúng giờ khai cuộc
            if settings.notifyAtKickoff {
                let content = UNMutableNotificationContent()
                content.title = "⚽ ĐẾN GIỜ BÓNG LĂN — MANCHESTER UNITED!"
                content.subtitle = match.vietnameseCompetitionName
                content.body = "\(match.matchTitle) bắt đầu ngay bây giờ! Mở RedPlan để theo dõi tỷ số theo thời gian thực."
                content.sound = .default
                if #available(iOS 15.0, *) {
                    content.interruptionLevel = .timeSensitive
                }
                let req = makeRequest(id: "redplan-match-ko-\(match.id)", date: match.kickoffDate, content: content)
                requests.append((match.kickoffDate, req))
            }
        }

        // 2. Lên lịch thông báo công việc của người dùng
        let upcomingTasks = tasks
            .filter { !$0.isCompleted && $0.reminder != .none && $0.startDate > now }
            .sorted { $0.startDate < $1.startDate }

        for task in upcomingTasks.prefix(30) {
            let offsetMin = max(0, task.reminder.rawValue)
            let fireDate = task.startDate.addingTimeInterval(-TimeInterval(offsetMin * 60))
            guard fireDate > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = offsetMin == 0 ? "⏰ Đến giờ: \(task.title)" : "⏰ Sắp đến giờ (\(offsetMin)p nữa): \(task.title)"
            content.subtitle = "\(task.category.title) • \(timeFmt.string(from: task.startDate))"
            content.body = task.notes.isEmpty ? "Mở RedPlan để hoàn thành đúng kế hoạch." : task.notes
            content.sound = .default

            let req = makeRequest(id: "redplan-task-\(task.id.uuidString)", date: fireDate, content: content)
            requests.append((fireDate, req))
        }

        // Giới hạn tối đa 55 thông báo gần nhất để chừa chỗ cho cảnh báo bàn thắng real-time
        for item in requests.sorted(by: { $0.fireDate < $1.fireDate }).prefix(55) {
            try? await center.add(item.request)
        }
    }

    // MARK: - Immediate Real-Time Live Score Alerts

    public func sendImmediateLiveAlert(_ alert: MatchLiveAlert) async {
        await refreshAuthorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else { return }

        let content = UNMutableNotificationContent()
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        let identifier: String
        switch alert {
        case .kickoff(let match):
            content.title = "⚽ TRẬN ĐẤU BẮT ĐẦU!"
            content.subtitle = match.vietnameseCompetitionName
            content.body = "\(match.matchTitle) đang diễn ra trực tiếp!"
            identifier = "redplan-live-ko-\(match.id)-\(Int(Date().timeIntervalSince1970))"

        case .goal(let match, let summary):
            content.title = "🔥 VÀOOO!! \(match.homeTeam.shortName) \(match.scoreDisplay) \(match.awayTeam.shortName)"
            content.subtitle = "\(match.vietnameseCompetitionName) • \(match.clockDisplay)"
            content.body = summary
            identifier = "redplan-live-goal-\(match.id)-\(match.homeScore ?? 0)-\(match.awayScore ?? 0)"

        case .halftime(let match):
            content.title = "⏱️ HẾT HIỆP 1: \(match.homeTeam.shortName) \(match.scoreDisplay) \(match.awayTeam.shortName)"
            content.subtitle = match.vietnameseCompetitionName
            content.body = "Trận đấu bước vào giờ nghỉ giữa hiệp."
            identifier = "redplan-live-ht-\(match.id)"

        case .fullTime(let match):
            let badge: String
            switch match.manUtdResult {
            case .win: badge = "🏆 CHIẾN THẮNG CHO MAN UTD!"
            case .draw: badge = "🤝 HÒA CHUNG CUỘC"
            case .loss: badge = "🏁 HẾT GIỜ"
            case .none: badge = "🏁 KẾT THÚC TRẬN ĐẤU"
            }
            content.title = "\(badge) \(match.homeTeam.shortName) \(match.scoreDisplay) \(match.awayTeam.shortName)"
            content.subtitle = match.vietnameseCompetitionName
            content.body = "Kết quả chính thức đã được cập nhật trong RedPlan."
            identifier = "redplan-live-ft-\(match.id)"
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try? await center.add(req)
    }

    // MARK: - Test Notification

    public func sendTestNotification() async {
        let granted = await requestPermission()
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = "🔴 RedPlan — Kiểm tra thông báo thành công!"
        content.subtitle = "Manchester United • Real-Time Alerts"
        content.body = "Khi đến giờ bóng lăn hoặc có bàn thắng, iPhone sẽ báo ngay lập tức."
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let req = UNNotificationRequest(identifier: "redplan-test-\(UUID().uuidString)", content: content, trigger: trigger)
        try? await center.add(req)
    }

    private func makeRequest(id: String, date: Date, content: UNNotificationContent) -> UNNotificationRequest {
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }
}
