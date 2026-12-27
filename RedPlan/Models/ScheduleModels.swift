import Foundation

// MARK: - Auto-Scheduled Match Watch Block

public struct MatchWatchBlock: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let matchId: String
    public var match: FootballMatch
    public var watchStart: Date
    public var watchEnd: Date
    public var wasAdjustedToAvoidOtherMatch: Bool
    public var adjustmentNote: String?
    public var calendarEventIdentifier: String?

    public init(
        match: FootballMatch,
        watchStart: Date,
        watchEnd: Date,
        wasAdjustedToAvoidOtherMatch: Bool = false,
        adjustmentNote: String? = nil,
        calendarEventIdentifier: String? = nil
    ) {
        self.id = "watch-\(match.id)"
        self.matchId = match.id
        self.match = match
        self.watchStart = watchStart
        self.watchEnd = max(watchEnd, watchStart.addingTimeInterval(30 * 60))
        self.wasAdjustedToAvoidOtherMatch = wasAdjustedToAvoidOtherMatch
        self.adjustmentNote = adjustmentNote
        self.calendarEventIdentifier = calendarEventIdentifier
    }

    public var timeInterval: DateInterval {
        DateInterval(start: watchStart, end: watchEnd)
    }

    public var durationMinutes: Int {
        max(30, Int(round(watchEnd.timeIntervalSince(watchStart) / 60.0)))
    }
}

// MARK: - Schedule Settings

public struct ScheduleSettings: Codable, Equatable, Sendable {
    public var autoInsertMatchWatchTime: Bool
    public var preMatchBufferMinutes: Int
    public var matchDurationMinutes: Int
    public var extraTimeBufferForCups: Bool
    public var autoShiftConflictingTasks: Bool
    public var avoidOtherMatchesAutomatically: Bool
    public var dayStartHour: Int
    public var dayEndHour: Int
    public var notifyBeforeMatchMinutes: Int
    public var notifyAtKickoff: Bool
    public var notifyOnLiveGoals: Bool
    public var notifyOnFullTime: Bool
    public var syncWithAppleCalendar: Bool
    public var livePollingIntervalSeconds: Int
    public var enableLiveDemoMode: Bool
    /// 0 = Hệ thống, 1 = Sáng, 2 = Tối (mặc định Tối hợp icon RedPlan)
    public var appearanceMode: Int

    public init(
        autoInsertMatchWatchTime: Bool = true,
        preMatchBufferMinutes: Int = 15,
        matchDurationMinutes: Int = 120,
        extraTimeBufferForCups: Bool = true,
        autoShiftConflictingTasks: Bool = true,
        avoidOtherMatchesAutomatically: Bool = true,
        dayStartHour: Int = 7,
        dayEndHour: Int = 23,
        notifyBeforeMatchMinutes: Int = 15,
        notifyAtKickoff: Bool = true,
        notifyOnLiveGoals: Bool = true,
        notifyOnFullTime: Bool = true,
        syncWithAppleCalendar: Bool = false,
        livePollingIntervalSeconds: Int = 20,
        enableLiveDemoMode: Bool = false,
        appearanceMode: Int = 2
    ) {
        self.autoInsertMatchWatchTime = autoInsertMatchWatchTime
        self.preMatchBufferMinutes = preMatchBufferMinutes
        self.matchDurationMinutes = matchDurationMinutes
        self.extraTimeBufferForCups = extraTimeBufferForCups
        self.autoShiftConflictingTasks = autoShiftConflictingTasks
        self.avoidOtherMatchesAutomatically = avoidOtherMatchesAutomatically
        self.dayStartHour = dayStartHour
        self.dayEndHour = dayEndHour
        self.notifyBeforeMatchMinutes = notifyBeforeMatchMinutes
        self.notifyAtKickoff = notifyAtKickoff
        self.notifyOnLiveGoals = notifyOnLiveGoals
        self.notifyOnFullTime = notifyOnFullTime
        self.syncWithAppleCalendar = syncWithAppleCalendar
        self.livePollingIntervalSeconds = livePollingIntervalSeconds
        self.enableLiveDemoMode = enableLiveDemoMode
        self.appearanceMode = appearanceMode
    }
}

// MARK: - Unified Timeline Item

public enum TimelineItem: Identifiable, Hashable, Sendable {
    case task(PlanTask)
    case matchWatch(MatchWatchBlock)

    public var id: String {
        switch self {
        case .task(let task): return "task-\(task.id.uuidString)"
        case .matchWatch(let block): return block.id
        }
    }

    public var startDate: Date {
        switch self {
        case .task(let task): return task.startDate
        case .matchWatch(let block): return block.watchStart
        }
    }

    public var endDate: Date {
        switch self {
        case .task(let task): return task.endDate
        case .matchWatch(let block): return block.watchEnd
        }
    }
}

// MARK: - Conflict Models

public struct ConflictShiftRecord: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let taskId: UUID
    public let taskTitle: String
    public let previousStart: Date
    public let newStart: Date
    public let newEnd: Date
    public let reason: String

    public init(
        id: UUID = UUID(),
        taskId: UUID,
        taskTitle: String,
        previousStart: Date,
        newStart: Date,
        newEnd: Date,
        reason: String
    ) {
        self.id = id
        self.taskId = taskId
        self.taskTitle = taskTitle
        self.previousStart = previousStart
        self.newStart = newStart
        self.newEnd = newEnd
        self.reason = reason
    }
}

public struct UnresolvedConflict: Identifiable, Equatable, Sendable {
    public let id: String
    public let taskId: UUID
    public let taskTitle: String
    public let conflictingLabel: String
    public let suggestedStart: Date
    public let suggestedEnd: Date

    public init(
        taskId: UUID,
        taskTitle: String,
        conflictingLabel: String,
        suggestedStart: Date,
        suggestedEnd: Date
    ) {
        self.id = "\(taskId.uuidString)-\(conflictingLabel)"
        self.taskId = taskId
        self.taskTitle = taskTitle
        self.conflictingLabel = conflictingLabel
        self.suggestedStart = suggestedStart
        self.suggestedEnd = suggestedEnd
    }
}

public struct ScheduleReconciliationResult: Equatable, Sendable {
    public let tasks: [PlanTask]
    public let watchBlocks: [MatchWatchBlock]
    public let shiftedTasks: [ConflictShiftRecord]
    public let unresolvedConflicts: [UnresolvedConflict]

    public init(
        tasks: [PlanTask],
        watchBlocks: [MatchWatchBlock],
        shiftedTasks: [ConflictShiftRecord],
        unresolvedConflicts: [UnresolvedConflict]
    ) {
        self.tasks = tasks
        self.watchBlocks = watchBlocks
        self.shiftedTasks = shiftedTasks
        self.unresolvedConflicts = unresolvedConflicts
    }
}

// MARK: - Live Match Alert

public enum MatchLiveAlert: Equatable, Sendable {
    case kickoff(FootballMatch)
    case goal(match: FootballMatch, summary: String)
    case halftime(FootballMatch)
    case fullTime(FootballMatch)
}
