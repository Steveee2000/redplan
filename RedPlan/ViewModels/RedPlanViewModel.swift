import Combine
import Foundation
import SwiftUI
import UIKit

/// ViewModel trung tâm điều phối toàn bộ RedPlan:
/// - Quản lý công việc theo thời gian & lịch tích hợp
/// - Tải lịch thi đấu đội nam Manchester United ở mọi giải đấu (trừ giải nữ)
/// - Tự động chèn thời gian xem bóng đá & tự dời việc / tránh đụng trận khác
/// - Polling kết quả trực tiếp theo thời gian thực + bắn thông báo tức thì
@MainActor
public final class RedPlanViewModel: ObservableObject {
    public static let shared = RedPlanViewModel()

    @Published public var tasks: [PlanTask] = []
    @Published public var matches: [FootballMatch] = []
    @Published public var watchBlocks: [MatchWatchBlock] = []
    @Published public var settings: ScheduleSettings = ScheduleSettings()

    @Published public var recentShifts: [ConflictShiftRecord] = []
    @Published public var unresolvedConflicts: [UnresolvedConflict] = []

    @Published public var selectedDate: Date = Date()
    @Published public var isLoadingMatches: Bool = false
    @Published public var isPollingLive: Bool = false
    @Published public var lastRefreshDate: Date?
    @Published public var errorMessage: String?
    @Published public var liveToastMessage: String?

    // FotMob Hub State: Standings, MU Squad, Club News
    @Published public var standingsTables: [String: LeagueStandingsTable] = [:]
    @Published public var squadPlayers: [SquadPlayer] = []
    @Published public var clubNews: [ClubNewsItem] = []
    @Published public var isLoadingStandings: Bool = false
    @Published public var isLoadingSquad: Bool = false
    @Published public var isLoadingNews: Bool = false

    private let persistence = PersistenceStore.shared
    private let api = FootballAPIService.shared
    private let notifications = NotificationManager.shared
    private let calendarSync = CalendarSyncManager.shared

    private var pollingTask: Task<Void, Never>?
    private var demoTickCount: Int = 0

    public init() {
        self.settings = persistence.loadSettings()
        self.matches = persistence.loadCachedMatches()
        self.standingsTables = persistence.loadCachedStandings()
        self.squadPlayers = persistence.loadCachedSquad()

        if let savedTasks = persistence.loadTasks() {
            self.tasks = savedTasks
        } else {
            self.tasks = Self.makeStarterTasks()
            persistence.saveTasks(self.tasks)
        }

        reconcileAndPersist(notifyChange: false)
    }

    deinit {
        pollingTask?.cancel()
    }

    // MARK: - Lifecycle

    public func onAppear() {
        Task {
            await notifications.requestPermission()
            await refreshMatchesFromNetwork(force: true)
            await loadStandings(for: StandingLeague.premierLeague.rawValue, force: false)
            await loadSquad(force: false)
            startLivePollingLoop()
        }
    }

    public func handleSceneActive() {
        Task {
            await refreshMatchesFromNetwork(force: false)
            startLivePollingLoop()
        }
    }

    // MARK: - Computed Views & Helpers

    public var liveMatch: FootballMatch? {
        matches.first(where: { $0.status.isLiveOrHalftime })
    }

    public var nextUpcomingMatch: FootballMatch? {
        let now = Date()
        return matches
            .filter { $0.status == .scheduled && $0.kickoffDate >= now.addingTimeInterval(-10 * 60) }
            .sorted { $0.kickoffDate < $1.kickoffDate }
            .first
    }

    public var featuredMatch: FootballMatch? {
        liveMatch ?? nextUpcomingMatch ?? matches.last
    }

    public var upcomingMatches: [FootballMatch] {
        let now = Date()
        return matches
            .filter { $0.status.isLiveOrHalftime || ($0.status == .scheduled && $0.kickoffDate >= now.addingTimeInterval(-2 * 3600)) }
            .sorted { $0.kickoffDate < $1.kickoffDate }
    }

    public var completedMatches: [FootballMatch] {
        matches
            .filter { $0.status == .finished }
            .sorted { $0.kickoffDate > $1.kickoffDate }
    }

    public var availableCompetitions: [String] {
        let names = Set(matches.map(\.vietnameseCompetitionName))
        return ["Tất cả"] + names.sorted()
    }

    public func timelineItems(for date: Date) -> [TimelineItem] {
        let cal = Calendar.current
        let dayTasks = tasks
            .filter { cal.isDate($0.startDate, inSameDayAs: date) }
            .map { TimelineItem.task($0) }

        let dayMatches = watchBlocks
            .filter {
                cal.isDate($0.watchStart, inSameDayAs: date)
                || cal.isDate($0.match.kickoffDate, inSameDayAs: date)
            }
            .map { TimelineItem.matchWatch($0) }

        return (dayTasks + dayMatches).sorted { $0.startDate < $1.startDate }
    }

    public func hasMatch(on date: Date) -> Bool {
        let cal = Calendar.current
        return matches.contains { cal.isDate($0.kickoffDate, inSameDayAs: date) && $0.status != .cancelled && $0.status != .postponed }
    }

    public func hasLiveMatch(on date: Date) -> Bool {
        let cal = Calendar.current
        return matches.contains { cal.isDate($0.kickoffDate, inSameDayAs: date) && $0.status.isLiveOrHalftime }
    }

    public func taskCount(on date: Date) -> Int {
        let cal = Calendar.current
        return tasks.filter { cal.isDate($0.startDate, inSameDayAs: date) }.count
    }

    public func completedTaskCount(on date: Date) -> Int {
        let cal = Calendar.current
        return tasks.filter { cal.isDate($0.startDate, inSameDayAs: date) && $0.isCompleted }.count
    }

    public func watchBlock(for matchId: String) -> MatchWatchBlock? {
        watchBlocks.first(where: { $0.matchId == matchId })
    }

    // MARK: - Network & Real-Time Polling

    public func refreshMatchesFromNetwork(force: Bool = true) async {
        if !force, let last = lastRefreshDate, Date().timeIntervalSince(last) < 60 {
            return
        }
        isLoadingMatches = true
        errorMessage = nil
        defer { isLoadingMatches = false }

        do {
            var fetched = try await api.fetchAllManUtdMensMatches()
            fetched = fetched.filter { MatchFilter.isValidManUtdMensMatch($0) }

            // Bổ sung thông tin chi tiết (tỷ số live / thống kê / cầu thủ ghi bàn) cho trận đang live hoặc vừa mới đá
            let liveCandidates = fetched.filter { $0.isWithinLivePollingWindow() }
            for liveCandidate in liveCandidates {
                if let enriched = try? await api.fetchLiveMatchSummary(for: liveCandidate),
                   let idx = fetched.firstIndex(where: { $0.id == liveCandidate.id }) {
                    fetched[idx] = enriched
                }
            }

            let previous = self.matches
            if settings.enableLiveDemoMode {
                let demo = self.matches.first(where: { $0.source == "demo" }) ?? makeDemoLiveMatch()
                fetched.insert(demo, at: 0)
            }

            self.matches = fetched.sorted { $0.kickoffDate < $1.kickoffDate }
            self.lastRefreshDate = Date()
            persistence.saveCachedMatches(self.matches)

            await processLiveAlerts(previous: previous, updated: self.matches)
            reconcileAndPersist(notifyChange: true)
        } catch {
            if matches.isEmpty {
                errorMessage = "Không thể tải lịch Manchester United. Kiểm tra kết nối mạng và kéo xuống để thử lại."
            } else {
                errorMessage = "Đang hiển thị dữ liệu đã lưu gần nhất (mạng tạm gián đoạn)."
            }
        }
    }

    public func refreshMatchDetail(_ match: FootballMatch) async -> FootballMatch {
        guard match.source == "espn" else { return match }
        do {
            let enriched = try await api.fetchLiveMatchSummary(for: match)
            let previous = self.matches
            if let idx = matches.firstIndex(where: { $0.id == match.id }) {
                matches[idx] = enriched
                persistence.saveCachedMatches(matches)
                await processLiveAlerts(previous: previous, updated: matches)
                reconcileAndPersist(notifyChange: false)
            }
            return enriched
        } catch {
            return match
        }
    }

    public func startLivePollingLoop() {
        pollingTask?.cancel()
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let intervalSec = max(10, self.settings.livePollingIntervalSeconds)
                try? await Task.sleep(nanoseconds: UInt64(intervalSec) * 1_000_000_000)
                if Task.isCancelled { break }
                await self.pollLiveMatchesOnce()
            }
        }
    }

    public func pollLiveMatchesOnce() async {
        // Nếu bật chế độ mô phỏng trực tiếp (tùy chọn trong Cài đặt để test real-time bất cứ lúc nào)
        if settings.enableLiveDemoMode {
            await advanceDemoMatchTick()
            return
        }

        let candidates = matches.filter { $0.isWithinLivePollingWindow() && $0.source == "espn" }
        guard !candidates.isEmpty else {
            isPollingLive = false
            return
        }

        isPollingLive = true
        defer { isPollingLive = false }

        let previous = self.matches
        var updatedList = self.matches
        var didChange = false

        for candidate in candidates {
            if let fresh = try? await api.fetchLiveMatchSummary(for: candidate),
               let idx = updatedList.firstIndex(where: { $0.id == candidate.id }) {
                updatedList[idx] = fresh
                didChange = true
            }
        }

        if didChange {
            self.matches = updatedList
            self.lastRefreshDate = Date()
            persistence.saveCachedMatches(updatedList)
            await processLiveAlerts(previous: previous, updated: updatedList)
            // Cập nhật lại watchBlocks với tỷ số & trạng thái mới nhất
            self.watchBlocks = ScheduleConflictEngine.buildNonOverlappingWatchBlocks(matches: updatedList, settings: settings)
        }
    }

    public func performBackgroundRefresh() async -> Bool {
        await refreshMatchesFromNetwork(force: true)
        return errorMessage == nil
    }

    // MARK: - FotMob Hub Loaders (Standings, Squad, News)

    public func loadStandings(for leagueSlug: String, force: Bool = false) async {
        if !force, let cached = standingsTables[leagueSlug], !cached.entries.isEmpty,
           Date().timeIntervalSince(cached.lastUpdated) < 600 {
            return
        }
        isLoadingStandings = true
        defer { isLoadingStandings = false }
        if let table = try? await api.fetchStandings(for: leagueSlug), !table.entries.isEmpty {
            standingsTables[leagueSlug] = table
            persistence.saveCachedStandings(standingsTables)
        }
    }

    public func loadSquad(force: Bool = false) async {
        if !force && !squadPlayers.isEmpty { return }
        isLoadingSquad = true
        defer { isLoadingSquad = false }
        if let roster = try? await api.fetchManUtdSquad(), !roster.isEmpty {
            squadPlayers = roster
            persistence.saveCachedSquad(roster)
        }
    }

    public func loadClubNews(force: Bool = false) async {
        if !force && !clubNews.isEmpty { return }
        isLoadingNews = true
        defer { isLoadingNews = false }
        if let articles = try? await api.fetchManUtdNews() {
            clubNews = articles
        }
    }

    // MARK: - Task Management & Auto Conflict Avoidance

    public func addTask(_ task: PlanTask) {
        tasks.append(task)
        triggerHaptic(.success)
        reconcileAndPersist(notifyChange: true)
    }

    public func updateTask(_ task: PlanTask) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            var cleaned = task
            cleaned.autoMovedReason = nil
            tasks[idx] = cleaned
            triggerHaptic(.success)
            reconcileAndPersist(notifyChange: true)
        }
    }

    public func deleteTask(_ task: PlanTask) {
        tasks.removeAll { $0.id == task.id }
        triggerHaptic(.warning)
        reconcileAndPersist(notifyChange: true)
    }

    public func toggleTaskCompletion(_ task: PlanTask) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx].isCompleted.toggle()
            triggerHaptic(.light)
            reconcileAndPersist(notifyChange: true)
        }
    }

    public func applySuggestedSlot(for conflict: UnresolvedConflict) {
        if let idx = tasks.firstIndex(where: { $0.id == conflict.taskId }) {
            if tasks[idx].originalStartDate == nil {
                tasks[idx].originalStartDate = tasks[idx].startDate
            }
            tasks[idx].startDate = conflict.suggestedStart
            tasks[idx].endDate = conflict.suggestedEnd
            tasks[idx].autoMovedReason = "Đã dời sang giờ trống tránh \(conflict.conflictingLabel)"
            triggerHaptic(.success)
            reconcileAndPersist(notifyChange: true)
        }
    }

    public func restoreOriginalTime(for task: PlanTask) {
        guard let originalStart = task.originalStartDate,
              let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let duration = TimeInterval(task.durationMinutes * 60)
        tasks[idx].startDate = originalStart
        tasks[idx].endDate = originalStart.addingTimeInterval(duration)
        tasks[idx].isFlexible = false
        tasks[idx].originalStartDate = nil
        tasks[idx].autoMovedReason = nil
        reconcileAndPersist(notifyChange: true)
    }

    public func detectConflicts(start: Date, end: Date, excludingTaskId: UUID? = nil) -> [String] {
        ScheduleConflictEngine.detectConflicts(
            start: start,
            end: end,
            excludingTaskId: excludingTaskId,
            tasks: tasks,
            watchBlocks: watchBlocks
        )
    }

    public func suggestFreeSlot(durationMinutes: Int, preferredStart: Date, excludingTaskId: UUID? = nil) -> DateInterval {
        var busy: [DateInterval] = watchBlocks.map(\.timeInterval)
        for t in tasks where !t.isCompleted && t.id != excludingTaskId {
            busy.append(t.timeInterval)
        }
        return ScheduleConflictEngine.findNearestFreeSlot(
            duration: TimeInterval(max(15, durationMinutes) * 60),
            preferredStart: preferredStart,
            avoiding: busy,
            settings: settings,
            notBefore: Calendar.current.startOfDay(for: preferredStart)
        )
    }

    // MARK: - Settings & Calendar Sync

    public func updateSettings(_ newSettings: ScheduleSettings) {
        let demoChanged = newSettings.enableLiveDemoMode != settings.enableLiveDemoMode
        let pollingChanged = newSettings.livePollingIntervalSeconds != settings.livePollingIntervalSeconds
        settings = newSettings
        persistence.saveSettings(newSettings)

        if demoChanged {
            if newSettings.enableLiveDemoMode {
                demoTickCount = 0
                matches.removeAll { $0.source == "demo" }
                matches.insert(makeDemoLiveMatch(), at: 0)
            } else {
                matches.removeAll { $0.source == "demo" }
            }
        }

        reconcileAndPersist(notifyChange: true)

        if pollingChanged || demoChanged {
            startLivePollingLoop()
        }
    }

    public func syncNowWithAppleCalendar() async -> String {
        await calendarSync.syncToAppleCalendar(tasks: tasks, watchBlocks: watchBlocks)
    }

    public func dismissShiftBanner() {
        recentShifts.removeAll()
    }

    // MARK: - Core Reconciliation

    private func reconcileAndPersist(notifyChange: Bool) {
        let result = ScheduleConflictEngine.reconcileSchedule(
            tasks: tasks,
            matches: matches,
            settings: settings
        )

        self.tasks = result.tasks
        self.watchBlocks = result.watchBlocks
        self.unresolvedConflicts = result.unresolvedConflicts

        if !result.shiftedTasks.isEmpty {
            self.recentShifts = result.shiftedTasks
        }

        persistence.saveTasks(self.tasks)

        if notifyChange {
            let currentTasks = self.tasks
            let currentBlocks = self.watchBlocks
            let currentSettings = self.settings
            Task {
                await notifications.syncNotifications(
                    tasks: currentTasks,
                    watchBlocks: currentBlocks,
                    settings: currentSettings
                )
                if currentSettings.syncWithAppleCalendar {
                    _ = await calendarSync.syncToAppleCalendar(tasks: currentTasks, watchBlocks: currentBlocks)
                }
            }
        }
    }

    private func processLiveAlerts(previous: [FootballMatch], updated: [FootballMatch]) async {
        let alerts = ScheduleConflictEngine.detectLiveAlerts(previous: previous, updated: updated, settings: settings)
        for alert in alerts {
            await notifications.sendImmediateLiveAlert(alert)
            switch alert {
            case .goal(let m, let summary):
                showToast("⚽ VÀO!! \(m.homeTeam.shortName) \(m.scoreDisplay) \(m.awayTeam.shortName) • \(summary)")
                triggerHaptic(.success)
            case .kickoff(let m):
                showToast("🔴 Bắt đầu trận \(m.matchTitle)!")
            case .halftime(let m):
                showToast("⏱️ Hết hiệp 1: \(m.homeTeam.shortName) \(m.scoreDisplay) \(m.awayTeam.shortName)")
            case .fullTime(let m):
                showToast("🏁 Hết giờ: \(m.homeTeam.shortName) \(m.scoreDisplay) \(m.awayTeam.shortName)")
            }
        }
    }

    private func showToast(_ message: String) {
        liveToastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            if self.liveToastMessage == message {
                self.liveToastMessage = nil
            }
        }
    }

    // MARK: - Optional Real-Time Demo Mode (OFF by default)

    private func makeDemoLiveMatch() -> FootballMatch {
        let mu = TeamSide(
            id: "360",
            name: "Manchester United",
            shortName: "Man Utd",
            abbreviation: "MAN",
            logoURLString: "https://a.espncdn.com/i/teamlogos/soccer/500/360.png"
        )
        let liv = TeamSide(
            id: "364",
            name: "Liverpool",
            shortName: "Liverpool",
            abbreviation: "LIV",
            logoURLString: "https://a.espncdn.com/i/teamlogos/soccer/500/364.png"
        )
        return FootballMatch(
            id: "demo-live-mu",
            source: "demo",
            competitionSlug: "eng.1",
            competitionName: "English Premier League",
            roundName: "Mô phỏng trực tiếp",
            kickoffDate: Date().addingTimeInterval(-38 * 60),
            homeTeam: mu,
            awayTeam: liv,
            homeScore: 1,
            awayScore: 1,
            status: .live,
            clockDisplay: "38'",
            venueName: "Old Trafford",
            venueCity: "Manchester",
            events: [
                MatchEventItem(id: "d1", minute: "14'", kind: .goal, playerName: "Bruno Fernandes", assistName: "Amad Diallo", teamName: "Manchester United", isManUtd: true, detailText: "Bruno Fernandes (KT: Amad Diallo)"),
                MatchEventItem(id: "d2", minute: "29'", kind: .goal, playerName: "Mohamed Salah", teamName: "Liverpool", isManUtd: false, detailText: "Mohamed Salah")
            ],
            stats: [
                MatchStatItem(id: "poss", label: "Kiểm soát bóng", homeValue: "53%", awayValue: "47%"),
                MatchStatItem(id: "shots", label: "Tổng cú sút", homeValue: "9", awayValue: "6"),
                MatchStatItem(id: "sot", label: "Sút trúng đích", homeValue: "4", awayValue: "2"),
                MatchStatItem(id: "cor", label: "Phạt góc", homeValue: "5", awayValue: "3")
            ],
            homeLineup: TeamLineup(
                id: "360",
                teamName: "Manchester United",
                isHome: true,
                isManUtd: true,
                formation: "4-2-3-1",
                starters: [
                    MatchLineupPlayer(id: "dm1", name: "Senne Lammens", shortName: "Lammens", jersey: "1", positionAbbr: "GK", starter: true, formationPlace: 1, saves: 3, rating: 7.2),
                    MatchLineupPlayer(id: "dm2", name: "Noussair Mazraoui", shortName: "Mazraoui", jersey: "3", positionAbbr: "RB", starter: true, formationPlace: 2, rating: 6.9),
                    MatchLineupPlayer(id: "dm3", name: "Matthijs de Ligt", shortName: "de Ligt", jersey: "4", positionAbbr: "CB", starter: true, formationPlace: 5, rating: 7.1),
                    MatchLineupPlayer(id: "dm4", name: "Lisandro Martínez", shortName: "Martínez", jersey: "6", positionAbbr: "CB", starter: true, formationPlace: 6, yellowCards: 1, rating: 6.8),
                    MatchLineupPlayer(id: "dm5", name: "Diogo Dalot", shortName: "Dalot", jersey: "2", positionAbbr: "LB", starter: true, formationPlace: 3, rating: 7.0),
                    MatchLineupPlayer(id: "dm6", name: "Kobbie Mainoo", shortName: "Mainoo", jersey: "37", positionAbbr: "CM", starter: true, formationPlace: 4, rating: 7.4),
                    MatchLineupPlayer(id: "dm7", name: "Manuel Ugarte", shortName: "Ugarte", jersey: "25", positionAbbr: "CDM", starter: true, formationPlace: 8, rating: 7.0),
                    MatchLineupPlayer(id: "dm8", name: "Amad Diallo", shortName: "Amad", jersey: "16", positionAbbr: "RW", starter: true, formationPlace: 7, assists: 1, shotsOnTarget: 1, rating: 7.8),
                    MatchLineupPlayer(id: "dm9", name: "Bruno Fernandes", shortName: "Fernandes", jersey: "8", positionAbbr: "CAM", starter: true, formationPlace: 10, goals: 1, shots: 3, shotsOnTarget: 2, rating: 8.4),
                    MatchLineupPlayer(id: "dm10", name: "Marcus Rashford", shortName: "Rashford", jersey: "10", positionAbbr: "LW", starter: true, formationPlace: 11, shots: 2, shotsOnTarget: 1, rating: 7.2),
                    MatchLineupPlayer(id: "dm11", name: "Rasmus Højlund", shortName: "Højlund", jersey: "9", positionAbbr: "ST", starter: true, formationPlace: 9, shots: 2, rating: 7.0)
                ],
                substitutes: [
                    MatchLineupPlayer(id: "dms1", name: "Mason Mount", shortName: "Mount", jersey: "7", positionAbbr: "SUB", starter: false, formationPlace: 0),
                    MatchLineupPlayer(id: "dms2", name: "Luke Shaw", shortName: "Shaw", jersey: "23", positionAbbr: "SUB", starter: false, formationPlace: 0),
                    MatchLineupPlayer(id: "dms3", name: "Harry Maguire", shortName: "Maguire", jersey: "5", positionAbbr: "SUB", starter: false, formationPlace: 0)
                ]
            ),
            awayLineup: TeamLineup(
                id: "364",
                teamName: "Liverpool",
                isHome: false,
                isManUtd: false,
                formation: "4-3-3",
                starters: [
                    MatchLineupPlayer(id: "dl1", name: "Alisson Becker", shortName: "Alisson", jersey: "1", positionAbbr: "GK", starter: true, formationPlace: 1, saves: 2, rating: 6.9),
                    MatchLineupPlayer(id: "dl2", name: "Conor Bradley", shortName: "Bradley", jersey: "84", positionAbbr: "RB", starter: true, formationPlace: 2, rating: 6.6),
                    MatchLineupPlayer(id: "dl3", name: "Ibrahima Konaté", shortName: "Konaté", jersey: "5", positionAbbr: "CB", starter: true, formationPlace: 5, rating: 6.8),
                    MatchLineupPlayer(id: "dl4", name: "Virgil van Dijk", shortName: "van Dijk", jersey: "4", positionAbbr: "CB", starter: true, formationPlace: 6, rating: 7.1),
                    MatchLineupPlayer(id: "dl5", name: "Andy Robertson", shortName: "Robertson", jersey: "26", positionAbbr: "LB", starter: true, formationPlace: 3, rating: 6.7),
                    MatchLineupPlayer(id: "dl6", name: "Ryan Gravenberch", shortName: "Gravenberch", jersey: "38", positionAbbr: "CM", starter: true, formationPlace: 4, rating: 6.9),
                    MatchLineupPlayer(id: "dl7", name: "Alexis Mac Allister", shortName: "Mac Allister", jersey: "10", positionAbbr: "CM", starter: true, formationPlace: 8, rating: 7.0),
                    MatchLineupPlayer(id: "dl8", name: "Dominik Szoboszlai", shortName: "Szoboszlai", jersey: "8", positionAbbr: "CM", starter: true, formationPlace: 10, rating: 6.8),
                    MatchLineupPlayer(id: "dl9", name: "Mohamed Salah", shortName: "Salah", jersey: "11", positionAbbr: "RW", starter: true, formationPlace: 7, goals: 1, shots: 3, shotsOnTarget: 2, rating: 7.9),
                    MatchLineupPlayer(id: "dl10", name: "Cody Gakpo", shortName: "Gakpo", jersey: "18", positionAbbr: "ST", starter: true, formationPlace: 9, rating: 6.7),
                    MatchLineupPlayer(id: "dl11", name: "Luis Díaz", shortName: "Díaz", jersey: "7", positionAbbr: "LW", starter: true, formationPlace: 11, rating: 6.8)
                ],
                substitutes: [
                    MatchLineupPlayer(id: "dls1", name: "Curtis Jones", shortName: "Jones", jersey: "17", positionAbbr: "SUB", starter: false, formationPlace: 0),
                    MatchLineupPlayer(id: "dls2", name: "Diogo Jota", shortName: "Jota", jersey: "20", positionAbbr: "SUB", starter: false, formationPlace: 0)
                ]
            ),
            commentary: [
                MatchCommentaryItem(id: "dc1", minute: "38'", text: "Manchester United đang dâng cao ép sân tại Old Trafford!", isHighlight: false),
                MatchCommentaryItem(id: "dc2", minute: "29'", text: "BÀN THẮNG! Mohamed Salah gỡ hòa 1-1 cho Liverpool sau pha cứa lòng chân trái.", isHighlight: true),
                MatchCommentaryItem(id: "dc3", minute: "14'", text: "VÀOOO!! Bruno Fernandes sút tung lưới Liverpool sau đường kiến tạo tinh tế của Amad Diallo!", isHighlight: true),
                MatchCommentaryItem(id: "dc4", minute: "1'", text: "Hiệp 1 bắt đầu tại Nhà hát của những Giấc mơ!", isHighlight: false)
            ],
            attendance: 74310
        )
    }

    private func advanceDemoMatchTick() async {
        guard let idx = matches.firstIndex(where: { $0.source == "demo" }) else { return }
        demoTickCount += 1
        let previous = matches
        var m = matches[idx]

        switch demoTickCount {
        case 1:
            m.clockDisplay = "45'+2'"
            m.status = .halftime
        case 2:
            m.status = .live
            m.clockDisplay = "67'"
            m.homeScore = 2
            m.events.append(MatchEventItem(
                id: "d3",
                minute: "67'",
                kind: .goal,
                playerName: "Rasmus Højlund",
                assistName: "Bruno Fernandes",
                teamName: "Manchester United",
                isManUtd: true,
                detailText: "Rasmus Højlund (KT: Bruno Fernandes)"
            ))
        case 3:
            m.clockDisplay = "88'"
            m.homeScore = 3
            m.events.append(MatchEventItem(
                id: "d4",
                minute: "88'",
                kind: .goal,
                playerName: "Kobbie Mainoo",
                teamName: "Manchester United",
                isManUtd: true,
                detailText: "Kobbie Mainoo"
            ))
        default:
            m.status = .finished
            m.clockDisplay = "FT"
        }

        m.lastUpdated = Date()
        matches[idx] = m
        await processLiveAlerts(previous: previous, updated: matches)
        watchBlocks = ScheduleConflictEngine.buildNonOverlappingWatchBlocks(matches: matches, settings: settings)
    }

    // MARK: - Starter Tasks & Haptics

    private static func makeStarterTasks() -> [PlanTask] {
        let cal = Calendar.current
        let today = Date()
        let morningStart = cal.date(bySettingHour: 9, minute: 0, second: 0, of: today) ?? today
        let afternoonStart = cal.date(bySettingHour: 15, minute: 0, second: 0, of: today) ?? today

        return [
            PlanTask(
                title: "Lập kế hoạch mục tiêu trong ngày",
                notes: "Kiểm tra tiến độ công việc chính trước khi trận đấu Manchester United bắt đầu.",
                startDate: morningStart,
                endDate: morningStart.addingTimeInterval(45 * 60),
                category: .work,
                priority: .high,
                isFlexible: true,
                reminder: .min15
            ),
            PlanTask(
                title: "Tập thể dục & thư giãn",
                notes: "Chuẩn bị tinh thần sẵn sàng cổ vũ Quỷ Đỏ!",
                startDate: afternoonStart,
                endDate: afternoonStart.addingTimeInterval(60 * 60),
                category: .health,
                priority: .medium,
                isFlexible: true,
                reminder: .min15
            )
        ]
    }

    private enum HapticKind { case success, warning, light }

    private func triggerHaptic(_ kind: HapticKind) {
        switch kind {
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
