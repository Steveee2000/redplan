import Foundation

// MARK: - Task Category

public enum TaskCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case work
    case study
    case personal
    case health
    case meeting
    case otherMatch

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .work: return "Công việc"
        case .study: return "Học tập"
        case .personal: return "Cá nhân"
        case .health: return "Sức khỏe"
        case .meeting: return "Cuộc họp"
        case .otherMatch: return "Trận bóng khác"
        }
    }

    public var iconName: String {
        switch self {
        case .work: return "briefcase.fill"
        case .study: return "book.fill"
        case .personal: return "person.fill"
        case .health: return "heart.fill"
        case .meeting: return "person.2.fill"
        case .otherMatch: return "sportscourt.fill"
        }
    }

    public var accentHex: String {
        switch self {
        case .work: return "#3B82F6"
        case .study: return "#A855F7"
        case .personal: return "#14B8A6"
        case .health: return "#22C55E"
        case .meeting: return "#F59E0B"
        case .otherMatch: return "#EC4899"
        }
    }
}

// MARK: - Task Priority

public enum TaskPriority: Int, Codable, CaseIterable, Identifiable, Comparable, Sendable {
    case low = 1
    case medium = 2
    case high = 3

    public var id: Int { rawValue }

    public static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var title: String {
        switch self {
        case .low: return "Thấp"
        case .medium: return "Trung bình"
        case .high: return "Cao"
        }
    }

    public var accentHex: String {
        switch self {
        case .low: return "#64748B"
        case .medium: return "#F59E0B"
        case .high: return "#EF4444"
        }
    }
}

// MARK: - Reminder Option

public enum ReminderOption: Int, Codable, CaseIterable, Identifiable, Sendable {
    case none = -1
    case atTime = 0
    case min5 = 5
    case min15 = 15
    case min30 = 30
    case hour1 = 60

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .none: return "Không nhắc"
        case .atTime: return "Đúng giờ"
        case .min5: return "Trước 5 phút"
        case .min15: return "Trước 15 phút"
        case .min30: return "Trước 30 phút"
        case .hour1: return "Trước 1 giờ"
        }
    }
}

// MARK: - Plan Task

public struct PlanTask: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var notes: String
    public var startDate: Date
    public var endDate: Date
    public var category: TaskCategory
    public var priority: TaskPriority
    public var isCompleted: Bool
    public var isFlexible: Bool
    public var reminder: ReminderOption
    public var calendarEventIdentifier: String?
    public var originalStartDate: Date?
    public var autoMovedReason: String?
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        startDate: Date,
        endDate: Date,
        category: TaskCategory = .work,
        priority: TaskPriority = .medium,
        isCompleted: Bool = false,
        isFlexible: Bool = true,
        reminder: ReminderOption = .min15,
        calendarEventIdentifier: String? = nil,
        originalStartDate: Date? = nil,
        autoMovedReason: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.startDate = startDate
        self.endDate = max(endDate, startDate.addingTimeInterval(15 * 60))
        self.category = category
        self.priority = priority
        self.isCompleted = isCompleted
        self.isFlexible = isFlexible
        self.reminder = reminder
        self.calendarEventIdentifier = calendarEventIdentifier
        self.originalStartDate = originalStartDate
        self.autoMovedReason = autoMovedReason
        self.createdAt = createdAt
    }

    public var durationMinutes: Int {
        max(15, Int(round(endDate.timeIntervalSince(startDate) / 60.0)))
    }

    public var timeInterval: DateInterval {
        DateInterval(start: startDate, end: max(endDate, startDate.addingTimeInterval(60)))
    }
}
