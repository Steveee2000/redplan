import Foundation

/// Động cơ lập lịch thông minh của RedPlan:
/// 1. Tự động chèn khung giờ xem trận đấu Manchester United (đội nam) vào lịch người dùng.
/// 2. Đảm bảo tuyệt đối KHÔNG trùng giữa các trận đấu với nhau (tự xử lý trùng lặp, cắt đệm sát giờ, ưu tiên giải chính).
/// 3. Tự động dời công việc linh hoạt (và trận bóng khác) sang khung giờ trống gần nhất khi đụng giờ đá của MU.
/// 4. Phát hiện thay đổi tỷ số/trạng thái theo thời gian thực để bắn thông báo tức thì.
public enum ScheduleConflictEngine {

    // MARK: - 1. Auto-Insert Non-Overlapping Match Watch Blocks

    /// Tạo danh sách khung giờ xem bóng đá MU không bao giờ đụng nhau giữa các trận.
    public static func buildNonOverlappingWatchBlocks(
        matches: [FootballMatch],
        settings: ScheduleSettings
    ) -> [MatchWatchBlock] {
        guard settings.autoInsertMatchWatchTime else { return [] }

        // 1. Lọc trận đội nam MU hợp lệ, bỏ trận bị hủy/hoãn và loại bỏ bản sao
        let validMatches = deduplicateMatches(
            matches.filter { MatchFilter.isValidManUtdMensMatch($0) && $0.status != .cancelled && $0.status != .postponed }
        )

        // 2. Sắp xếp theo giờ bóng lăn tăng dần; nếu trùng giờ chính xác thì ưu tiên giải có thứ hạng cao hơn
        let sorted = validMatches.sorted { a, b in
            if a.kickoffDate != b.kickoffDate {
                return a.kickoffDate < b.kickoffDate
            }
            return a.competitionPriority > b.competitionPriority
        }

        var blocks: [MatchWatchBlock] = []
        let preSeconds = TimeInterval(max(0, settings.preMatchBufferMinutes) * 60)

        for match in sorted {
            let baseDurationMin = max(90, settings.matchDurationMinutes)
            let cupExtraMin = (settings.extraTimeBufferForCups && match.isKnockoutOrCup) ? 25 : 0
            let totalDurationSeconds = TimeInterval((baseDurationMin + cupExtraMin) * 60)

            var proposedStart = match.kickoffDate.addingTimeInterval(-preSeconds)
            let proposedEnd = match.kickoffDate.addingTimeInterval(totalDurationSeconds)
            var adjusted = false
            var adjustmentNote: String? = nil

            // Kiểm tra đụng với trận ngay trước đó trong danh sách (tránh đụng trận khác)
            if var previous = blocks.last, proposedStart < previous.watchEnd {
                // Nếu 2 trận có giờ bóng lăn gần như trùng hẳn nhau (ví dụ đá giao hữu trùng lịch giải chính)
                if match.kickoffDate < previous.match.kickoffDate.addingTimeInterval(90 * 60) {
                    if match.competitionPriority > previous.match.competitionPriority {
                        // Giải hiện tại ưu tiên cao hơn -> thay thế trận cũ bằng trận ưu tiên hơn
                        blocks.removeLast()
                        adjusted = true
                        adjustmentNote = "Ưu tiên \(match.vietnameseCompetitionName), tránh trùng trận \(previous.match.matchTitle)"
                    } else {
                        // Giữ trận ưu tiên cao hơn, bỏ qua trận phụ trùng hoàn toàn để tránh đụng lịch
                        continue
                    }
                } else {
                    // Hai trận nối tiếp sát nhau: cắt bớt phần đệm giữa 2 trận để KHÔNG bao giờ chồng lấn
                    if previous.watchEnd <= match.kickoffDate {
                        // Chỉ đụng phần pre-match buffer của trận sau
                        proposedStart = previous.watchEnd
                        adjusted = true
                        adjustmentNote = "Tự động điều chỉnh giờ chuẩn bị để không đụng trận \(previous.match.matchTitle)"
                    } else {
                        // Đụng phần kết thúc trận trước với đầu trận sau -> chia mốc sạch tại giờ bóng lăn trận sau
                        previous.watchEnd = max(previous.watchStart.addingTimeInterval(90 * 60), match.kickoffDate)
                        previous.wasAdjustedToAvoidOtherMatch = true
                        previous.adjustmentNote = "Tự động thu gọn cuối trận để không đụng \(match.matchTitle)"
                        blocks[blocks.count - 1] = previous

                        proposedStart = previous.watchEnd
                        adjusted = true
                        adjustmentNote = "Tự động nối tiếp ngay sau trận \(previous.match.matchTitle) để tránh đụng lịch"
                    }
                }
            }

            let safeEnd = max(proposedEnd, proposedStart.addingTimeInterval(60 * 60))
            let block = MatchWatchBlock(
                match: match,
                watchStart: proposedStart,
                watchEnd: safeEnd,
                wasAdjustedToAvoidOtherMatch: adjusted,
                adjustmentNote: adjustmentNote
            )
            blocks.append(block)
        }

        return blocks
    }

    /// Loại bỏ các bản ghi trận đấu trùng lặp (cùng ID hoặc cùng đối thủ trong vòng 18 giờ).
    public static func deduplicateMatches(_ matches: [FootballMatch]) -> [FootballMatch] {
        var byId: [String: FootballMatch] = [:]
        for match in matches {
            if let existing = byId[match.id] {
                // Ưu tiên bản ghi có dữ liệu mới hơn hoặc đang live/đã có tỷ số
                if match.lastUpdated >= existing.lastUpdated || (match.homeScore != nil && existing.homeScore == nil) {
                    byId[match.id] = match
                }
            } else {
                byId[match.id] = match
            }
        }

        var unique: [FootballMatch] = []
        let sortedByTime = byId.values.sorted { $0.kickoffDate < $1.kickoffDate }
        for match in sortedByTime {
            let duplicateIndex = unique.firstIndex { other in
                let timeDiff = abs(other.kickoffDate.timeIntervalSince(match.kickoffDate))
                let sameOpponent = other.opponent.shortName.lowercased() == match.opponent.shortName.lowercased()
                return timeDiff < 18 * 3600 && sameOpponent
            }
            if let idx = duplicateIndex {
                // Ưu tiên nguồn ESPN so với nguồn fallback
                if match.source == "espn" && unique[idx].source != "espn" {
                    unique[idx] = match
                }
            } else {
                unique.append(match)
            }
        }
        return unique
    }

    // MARK: - 2. Reconcile User Tasks Against MU Match Watch Blocks

    /// Đồng bộ lịch công việc người dùng với các khung giờ xem MU:
    /// - Tự động dời các công việc linh hoạt / trận bóng khác nếu đụng giờ xem MU.
    /// - Ghi nhận cảnh báo kèm giờ gợi ý nếu công việc bị khóa cố định (`isFlexible == false`).
    public static func reconcileSchedule(
        tasks: [PlanTask],
        matches: [FootballMatch],
        settings: ScheduleSettings,
        calendar: Calendar = .current,
        now: Date = Date()
    ) -> ScheduleReconciliationResult {
        let watchBlocks = buildNonOverlappingWatchBlocks(matches: matches, settings: settings)
        let activeWatchBlocks = watchBlocks.filter { $0.watchEnd > now.addingTimeInterval(-30 * 60) }

        var updatedTasks = tasks
        var shiftedRecords: [ConflictShiftRecord] = []
        var unresolved: [UnresolvedConflict] = []

        // Tập hợp các khoảng thời gian đã được giữ chỗ (mọi khung giờ xem MU + công việc không bị dời)
        var occupiedIntervals: [DateInterval] = activeWatchBlocks.map { $0.timeInterval }

        // Giữ nguyên chỗ của các task đã hoàn thành hoặc cố định trước
        for task in updatedTasks where task.isCompleted || !task.isFlexible {
            occupiedIntervals.append(task.timeInterval)
        }

        // Xử lý từng task chưa hoàn thành theo thứ tự ưu tiên cao trước -> giờ sớm trước
        let indicesByPriority = updatedTasks.indices.sorted { i, j in
            let a = updatedTasks[i]
            let b = updatedTasks[j]
            if a.priority != b.priority { return a.priority > b.priority }
            return a.startDate < b.startDate
        }

        for idx in indicesByPriority {
            var task = updatedTasks[idx]
            if task.isCompleted { continue }

            // Tìm xem task này có đụng trận MU nào không
            guard let collidingBlock = activeWatchBlocks.first(where: { intervalsOverlap(task.timeInterval, $0.timeInterval) }) else {
                if task.isFlexible {
                    occupiedIntervals.append(task.timeInterval)
                }
                continue
            }

            let duration = TimeInterval(task.durationMinutes * 60)
            let canAutoMove: Bool = {
                if task.category == .otherMatch {
                    return settings.avoidOtherMatchesAutomatically && task.isFlexible
                }
                return settings.autoShiftConflictingTasks && task.isFlexible
            }()

            let freeSlot = findNearestFreeSlot(
                duration: duration,
                preferredStart: task.startDate,
                avoiding: occupiedIntervals,
                settings: settings,
                calendar: calendar,
                notBefore: min(task.startDate, now)
            )

            if canAutoMove {
                let oldStart = task.startDate
                if task.originalStartDate == nil {
                    task.originalStartDate = oldStart
                }
                task.startDate = freeSlot.start
                task.endDate = freeSlot.end
                let reason = task.category == .otherMatch
                    ? "Tự động dời trận bóng khác để tránh đụng MU vs \(collidingBlock.match.opponent.shortName)"
                    : "Tự động dời để tránh đụng giờ xem MU vs \(collidingBlock.match.opponent.shortName)"
                task.autoMovedReason = reason
                updatedTasks[idx] = task
                occupiedIntervals.append(freeSlot)

                shiftedRecords.append(ConflictShiftRecord(
                    taskId: task.id,
                    taskTitle: task.title,
                    previousStart: oldStart,
                    newStart: freeSlot.start,
                    newEnd: freeSlot.end,
                    reason: reason
                ))
            } else {
                unresolved.append(UnresolvedConflict(
                    taskId: task.id,
                    taskTitle: task.title,
                    conflictingLabel: "Trận MU: \(collidingBlock.match.matchTitle)",
                    suggestedStart: freeSlot.start,
                    suggestedEnd: freeSlot.end
                ))
            }
        }

        return ScheduleReconciliationResult(
            tasks: updatedTasks,
            watchBlocks: watchBlocks,
            shiftedTasks: shiftedRecords,
            unresolvedConflicts: unresolved
        )
    }

    // MARK: - 3. Real-Time Conflict Check & Smart Free-Slot Suggestion

    /// Kiểm tra nhanh 1 khoảng thời gian người dùng đang chọn có bị trùng với trận MU hoặc công việc khác hay không.
    public static func detectConflicts(
        start: Date,
        end: Date,
        excludingTaskId: UUID? = nil,
        tasks: [PlanTask],
        watchBlocks: [MatchWatchBlock]
    ) -> [String] {
        let candidate = DateInterval(start: start, end: max(end, start.addingTimeInterval(60)))
        var messages: [String] = []

        for block in watchBlocks where intervalsOverlap(candidate, block.timeInterval) {
            messages.append("Trùng giờ xem MU: \(block.match.matchTitle) (\(block.match.vietnameseCompetitionName))")
        }

        for task in tasks where !task.isCompleted && task.id != excludingTaskId {
            if intervalsOverlap(candidate, task.timeInterval) {
                let prefix = task.category == .otherMatch ? "Trùng trận bóng khác" : "Trùng công việc"
                messages.append("\(prefix): \(task.title)")
            }
        }

        return messages
    }

    /// Tìm khung giờ trống gần nhất (bước nhảy 15 phút) không đụng bất kỳ trận MU hay công việc nào khác.
    public static func findNearestFreeSlot(
        duration: TimeInterval,
        preferredStart: Date,
        avoiding busyIntervals: [DateInterval],
        settings: ScheduleSettings,
        calendar: Calendar = .current,
        notBefore: Date? = nil
    ) -> DateInterval {
        let safeDuration = max(15 * 60, duration)
        let stepSeconds: TimeInterval = 15 * 60
        let roundedPreferred = roundToQuarterHour(preferredStart)
        let minAllowed = notBefore.map { roundToQuarterHour($0) }

        // Tìm đối xứng quanh giờ gốc trong phạm vi +/- 12 tiếng trước, sau đó mở rộng sang ngày kế tiếp (tối đa 5 ngày)
        let maxSteps = 96 * 5
        for step in 0...maxSteps {
            let candidates: [Date]
            if step == 0 {
                candidates = [roundedPreferred]
            } else {
                let offset = TimeInterval(step) * stepSeconds
                // Ưu tiên đẩy lên sớm hơn trước giờ bóng lăn hoặc ngay sau trận đấu
                candidates = [
                    roundedPreferred.addingTimeInterval(-offset),
                    roundedPreferred.addingTimeInterval(offset)
                ]
            }

            for startCandidate in candidates {
                if let floor = minAllowed, startCandidate < floor { continue }
                let endCandidate = startCandidate.addingTimeInterval(safeDuration)

                guard isWithinWakingHours(start: startCandidate, end: endCandidate, settings: settings, calendar: calendar) else {
                    continue
                }

                let interval = DateInterval(start: startCandidate, end: endCandidate)
                if !busyIntervals.contains(where: { intervalsOverlap(interval, $0) }) {
                    return interval
                }
            }
        }

        // Fallback an toàn: xếp ngay sau khoảng bận cuối cùng
        let latestEnd = busyIntervals.map(\.end).max() ?? roundedPreferred
        let fallbackStart = roundToQuarterHour(max(latestEnd, roundedPreferred))
        return DateInterval(start: fallbackStart, end: fallbackStart.addingTimeInterval(safeDuration))
    }

    // MARK: - 4. Real-Time Live Score Change Detection

    /// So sánh dữ liệu trận đấu trước và sau khi cập nhật real-time để sinh cảnh báo thông báo.
    public static func detectLiveAlerts(
        previous: [FootballMatch],
        updated: [FootballMatch],
        settings: ScheduleSettings
    ) -> [MatchLiveAlert] {
        let prevMap = Dictionary(uniqueKeysWithValues: previous.map { ($0.id, $0) })
        var alerts: [MatchLiveAlert] = []

        for match in updated {
            guard let old = prevMap[match.id] else { continue }

            // 1. Trận đấu vừa khai cuộc
            if settings.notifyAtKickoff && old.status == .scheduled && match.status == .live {
                alerts.append(.kickoff(match))
            }

            // 2. Có bàn thắng mới!
            if settings.notifyOnLiveGoals,
               let newH = match.homeScore, let newA = match.awayScore {
                let oldH = old.homeScore ?? 0
                let oldA = old.awayScore ?? 0
                if (newH > oldH || newA > oldA) && (old.status == .live || old.status == .halftime || match.status == .live || match.status == .finished) {
                    let scoringTeam = newH > oldH ? match.homeTeam.shortName : match.awayTeam.shortName
                    let latestGoal = match.events.last(where: { $0.kind == .goal || $0.kind == .penalty || $0.kind == .ownGoal })
                    let summary: String
                    if let goal = latestGoal {
                        summary = "\(scoringTeam) ghi bàn (\(goal.playerName) \(goal.minute))!"
                    } else {
                        summary = "\(scoringTeam) vừa ghi bàn! (\(match.clockDisplay))"
                    }
                    alerts.append(.goal(match: match, summary: summary))
                }
            }

            // 3. Nghỉ giữa hiệp
            if old.status == .live && match.status == .halftime {
                alerts.append(.halftime(match))
            }

            // 4. Kết thúc trận đấu
            if settings.notifyOnFullTime && old.status != .finished && match.status == .finished {
                alerts.append(.fullTime(match))
            }
        }

        return alerts
    }

    // MARK: - Interval Helpers

    public static func intervalsOverlap(_ a: DateInterval, _ b: DateInterval) -> Bool {
        a.start < b.end && b.start < a.end
    }

    private static func roundToQuarterHour(_ date: Date) -> Date {
        let seconds = date.timeIntervalSince1970
        let step: TimeInterval = 15 * 60
        let rounded = (seconds / step).rounded() * step
        return Date(timeIntervalSince1970: rounded)
    }

    private static func isWithinWakingHours(
        start: Date,
        end: Date,
        settings: ScheduleSettings,
        calendar: Calendar
    ) -> Bool {
        let startHour = calendar.component(.hour, from: start)
        let endHour = calendar.component(.hour, from: end)
        let endMin = calendar.component(.minute, from: end)

        let minHour = max(0, min(22, settings.dayStartHour))
        let maxHour = max(minHour + 1, min(23, settings.dayEndHour))

        // Không đẩy công việc xuyên qua nửa đêm nếu nằm ngoài khung sinh hoạt
        guard calendar.isDate(start, inSameDayAs: end) else { return false }
        if startHour < minHour { return false }
        if endHour > maxHour || (endHour == maxHour && endMin > 30) { return false }
        return true
    }
}
