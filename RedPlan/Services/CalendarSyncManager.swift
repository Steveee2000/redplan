import Combine
import EventKit
import Foundation
import UIKit

/// Đồng bộ trực tiếp công việc RedPlan và lịch xem trận Manchester United sang ứng dụng Lịch (Apple Calendar) trên iPhone.
@MainActor
public final class CalendarSyncManager: ObservableObject {
    public static let shared = CalendarSyncManager()

    private let store = EKEventStore()
    private let calendarTitle = "RedPlan - Man Utd"

    @Published public private(set) var isAuthorized: Bool = false
    @Published public private(set) var lastSyncSummary: String = "Chưa đồng bộ Lịch iPhone"

    private init() {
        refreshAuthorizationState()
    }

    public func refreshAuthorizationState() {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            isAuthorized = (status == .fullAccess || status == .writeOnly)
        } else {
            isAuthorized = (status == .authorized)
        }
    }

    @discardableResult
    public func requestAccess() async -> Bool {
        do {
            let granted: Bool
            if #available(iOS 17.0, *) {
                granted = try await store.requestFullAccessToEvents()
            } else {
                granted = try await withCheckedThrowingContinuation { continuation in
                    store.requestAccess(to: .event) { ok, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: ok)
                        }
                    }
                }
            }
            refreshAuthorizationState()
            return granted
        } catch {
            refreshAuthorizationState()
            return false
        }
    }

    /// Đồng bộ các khung giờ xem MU sắp tới và công việc chưa xong vào Lịch iPhone ("RedPlan - Man Utd").
    public func syncToAppleCalendar(
        tasks: [PlanTask],
        watchBlocks: [MatchWatchBlock]
    ) async -> String {
        if !isAuthorized {
            let ok = await requestAccess()
            guard ok else {
                lastSyncSummary = "Chưa được cấp quyền truy cập Lịch iPhone"
                return lastSyncSummary
            }
        }

        guard let targetCal = findOrCreateRedPlanCalendar() else {
            lastSyncSummary = "Không tìm thấy nguồn Lịch khả dụng trên iPhone"
            return lastSyncSummary
        }

        let now = Date()
        let windowStart = Calendar.current.date(byAdding: .day, value: -2, to: now) ?? now
        let windowEnd = Calendar.current.date(byAdding: .day, value: 90, to: now) ?? now

        // Đọc sự kiện hiện có trong lịch RedPlan để cập nhật thay vì tạo trùng
        let predicate = store.predicateForEvents(withStart: windowStart, end: windowEnd, calendars: [targetCal])
        let existingEvents = store.events(matching: predicate)
        var existingByTag: [String: EKEvent] = [:]
        for ev in existingEvents {
            if let tag = extractRedPlanTag(from: ev.notes) {
                existingByTag[tag] = ev
            }
        }

        var syncedMatches = 0
        var syncedTasks = 0

        // 1. Đồng bộ khung giờ xem bóng đá Manchester United
        for block in watchBlocks where block.watchEnd >= windowStart && block.watchStart <= windowEnd {
            let tag = "MU-\(block.matchId)"
            let event = existingByTag[tag] ?? EKEvent(eventStore: store)
            event.calendar = targetCal
            event.title = "⚽ Xem MU: \(block.match.matchTitle)"
            event.startDate = block.watchStart
            event.endDate = block.watchEnd
            event.location = block.match.venueName.isEmpty ? nil : block.match.venueName
            event.notes = """
            Giải đấu: \(block.match.vietnameseCompetitionName)
            Khung giờ xem bóng đá được RedPlan tự động chèn (tránh đụng trận khác).
            [RedPlanID:\(tag)]
            """
            event.alarms = [EKAlarm(relativeOffset: -15 * 60)]
            if (try? store.save(event, span: .thisEvent, commit: false)) != nil {
                syncedMatches += 1
            }
        }

        // 2. Đồng bộ công việc chưa hoàn thành của người dùng
        for task in tasks where !task.isCompleted && task.endDate >= windowStart && task.startDate <= windowEnd {
            let tag = "TASK-\(task.id.uuidString)"
            let event = existingByTag[tag] ?? EKEvent(eventStore: store)
            event.calendar = targetCal
            event.title = "[\(task.category.title)] \(task.title)"
            event.startDate = task.startDate
            event.endDate = task.endDate
            let noteBody = task.notes.isEmpty ? "Quản lý bởi RedPlan." : task.notes
            event.notes = "\(noteBody)\n[RedPlanID:\(tag)]"
            if task.reminder != .none {
                event.alarms = [EKAlarm(relativeOffset: -TimeInterval(max(0, task.reminder.rawValue) * 60))]
            } else {
                event.alarms = nil
            }
            if (try? store.save(event, span: .thisEvent, commit: false)) != nil {
                syncedTasks += 1
            }
        }

        do {
            try store.commit()
            let fmt = DateFormatter()
            fmt.locale = Locale(identifier: "vi_VN")
            fmt.dateFormat = "HH:mm dd/MM"
            lastSyncSummary = "Đã đồng bộ \(syncedMatches) trận MU & \(syncedTasks) công việc lúc \(fmt.string(from: Date()))"
        } catch {
            lastSyncSummary = "Lỗi đồng bộ Lịch iPhone: \(error.localizedDescription)"
        }
        return lastSyncSummary
    }

    private func findOrCreateRedPlanCalendar() -> EKCalendar? {
        if let existing = store.calendars(for: .event).first(where: { $0.title == calendarTitle }) {
            return existing
        }

        let newCal = EKCalendar(for: .event, eventStore: store)
        newCal.title = calendarTitle
        newCal.cgColor = UIColor(red: 0.855, green: 0.161, blue: 0.110, alpha: 1.0).cgColor

        if let defaultSource = store.defaultCalendarForNewEvents?.source {
            newCal.source = defaultSource
        } else if let localSource = store.sources.first(where: { $0.sourceType == .local || $0.sourceType == .calDAV }) {
            newCal.source = localSource
        } else {
            return store.defaultCalendarForNewEvents
        }

        do {
            try store.saveCalendar(newCal, commit: true)
            return newCal
        } catch {
            return store.defaultCalendarForNewEvents
        }
    }

    private func extractRedPlanTag(from notes: String?) -> String? {
        guard let notes,
              let startRange = notes.range(of: "[RedPlanID:"),
              let endRange = notes.range(of: "]", range: startRange.upperBound..<notes.endIndex) else {
            return nil
        }
        return String(notes[startRange.upperBound..<endRange.lowerBound])
    }
}
