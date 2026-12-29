import Foundation

// MARK: - Match Status

public enum MatchStatus: String, Codable, Hashable, Sendable {
    case scheduled
    case live
    case halftime
    case finished
    case postponed
    case cancelled

    public var isLiveOrHalftime: Bool {
        self == .live || self == .halftime
    }

    public var isActiveForScheduling: Bool {
        self == .scheduled || self == .live || self == .halftime
    }

    public var vietnameseLabel: String {
        switch self {
        case .scheduled: return "Sắp diễn ra"
        case .live: return "TRỰC TIẾP"
        case .halftime: return "Nghỉ giữa hiệp"
        case .finished: return "Kết thúc"
        case .postponed: return "Tạm hoãn"
        case .cancelled: return "Đã hủy"
        }
    }
}

// MARK: - Match Result For Man Utd

public enum ManUtdResult: String, Codable, Hashable, Sendable {
    case win = "T"
    case draw = "H"
    case loss = "B"

    public var vietnameseTitle: String {
        switch self {
        case .win: return "Thắng"
        case .draw: return "Hòa"
        case .loss: return "Thua"
        }
    }
}

// MARK: - Team Side

public struct TeamSide: Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String
    public let abbreviation: String
    public let logoURLString: String?

    public init(
        id: String,
        name: String,
        shortName: String,
        abbreviation: String,
        logoURLString: String? = nil
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.abbreviation = abbreviation
        self.logoURLString = logoURLString
    }

    public var isManchesterUnited: Bool {
        if id == "360" || id == "133612" { return true }
        let lower = name.lowercased()
        return lower.contains("manchester united") || lower == "man utd" || lower == "man united"
    }

    public var logoURL: URL? {
        guard let str = logoURLString, !str.isEmpty else { return nil }
        return URL(string: str)
    }
}

// MARK: - Match Events & Stats

public enum MatchEventKind: String, Codable, Hashable, Sendable {
    case goal
    case penalty
    case ownGoal
    case yellowCard
    case redCard
    case substitution
    case other

    public var iconName: String {
        switch self {
        case .goal, .penalty, .ownGoal: return "soccerball"
        case .yellowCard: return "rectangle.portrait.fill"
        case .redCard: return "rectangle.portrait.fill"
        case .substitution: return "arrow.left.arrow.right"
        case .other: return "sparkles"
        }
    }
}

public struct MatchEventItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let minute: String
    public let kind: MatchEventKind
    public let playerName: String
    public let assistName: String?
    public let teamName: String
    public let isManUtd: Bool
    public let detailText: String

    public init(
        id: String,
        minute: String,
        kind: MatchEventKind,
        playerName: String,
        assistName: String? = nil,
        teamName: String,
        isManUtd: Bool,
        detailText: String
    ) {
        self.id = id
        self.minute = minute
        self.kind = kind
        self.playerName = playerName
        self.assistName = assistName
        self.teamName = teamName
        self.isManUtd = isManUtd
        self.detailText = detailText
    }
}

public struct MatchStatItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let homeValue: String
    public let awayValue: String

    public init(id: String, label: String, homeValue: String, awayValue: String) {
        self.id = id
        self.label = label
        self.homeValue = homeValue
        self.awayValue = awayValue
    }
}

// MARK: - Football Match

public struct FootballMatch: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let source: String
    public let competitionSlug: String
    public let competitionName: String
    public let roundName: String?
    public let kickoffDate: Date
    public let homeTeam: TeamSide
    public let awayTeam: TeamSide
    public var homeScore: Int?
    public var awayScore: Int?
    public var status: MatchStatus
    public var clockDisplay: String
    public let venueName: String
    public let venueCity: String
    public var events: [MatchEventItem]
    public var stats: [MatchStatItem]
    public var homeLineup: TeamLineup?
    public var awayLineup: TeamLineup?
    public var commentary: [MatchCommentaryItem]
    public var formGuides: [TeamFormGuide]
    public var attendance: Int?
    public var lastUpdated: Date

    public init(
        id: String,
        source: String = "espn",
        competitionSlug: String,
        competitionName: String,
        roundName: String? = nil,
        kickoffDate: Date,
        homeTeam: TeamSide,
        awayTeam: TeamSide,
        homeScore: Int? = nil,
        awayScore: Int? = nil,
        status: MatchStatus = .scheduled,
        clockDisplay: String = "",
        venueName: String = "",
        venueCity: String = "",
        events: [MatchEventItem] = [],
        stats: [MatchStatItem] = [],
        homeLineup: TeamLineup? = nil,
        awayLineup: TeamLineup? = nil,
        commentary: [MatchCommentaryItem] = [],
        formGuides: [TeamFormGuide] = [],
        attendance: Int? = nil,
        lastUpdated: Date = Date()
    ) {
        self.id = id
        self.source = source
        self.competitionSlug = competitionSlug
        self.competitionName = competitionName
        self.roundName = roundName
        self.kickoffDate = kickoffDate
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.homeScore = homeScore
        self.awayScore = awayScore
        self.status = status
        self.clockDisplay = clockDisplay
        self.venueName = venueName
        self.venueCity = venueCity
        self.events = events
        self.stats = stats
        self.homeLineup = homeLineup
        self.awayLineup = awayLineup
        self.commentary = commentary
        self.formGuides = formGuides
        self.attendance = attendance
        self.lastUpdated = lastUpdated
    }

    public var isManUtdHome: Bool {
        homeTeam.isManchesterUnited
    }

    public var opponent: TeamSide {
        isManUtdHome ? awayTeam : homeTeam
    }

    public var matchTitle: String {
        "\(homeTeam.shortName) vs \(awayTeam.shortName)"
    }

    public var scoreDisplay: String {
        if let h = homeScore, let a = awayScore {
            return "\(h) - \(a)"
        }
        return "vs"
    }

    public var vietnameseCompetitionName: String {
        MatchFilter.vietnameseCompetitionName(slug: competitionSlug, fallback: competitionName)
    }

    public var competitionPriority: Int {
        MatchFilter.competitionPriority(slug: competitionSlug, name: competitionName)
    }

    public var isKnockoutOrCup: Bool {
        let slug = competitionSlug.lowercased()
        return slug.contains("fa") || slug.contains("cup") || slug.contains("charity") || slug.contains("super_cup")
    }

    public var manUtdResult: ManUtdResult? {
        guard status == .finished, let h = homeScore, let a = awayScore else { return nil }
        let muGoals = isManUtdHome ? h : a
        let oppGoals = isManUtdHome ? a : h
        if muGoals > oppGoals { return .win }
        if muGoals < oppGoals { return .loss }
        return .draw
    }

    public func isWithinLivePollingWindow(now: Date = Date()) -> Bool {
        if status.isLiveOrHalftime { return true }
        guard status == .scheduled else { return false }
        let delta = now.timeIntervalSince(kickoffDate)
        // Start polling 15 minutes before kickoff through 165 minutes after kickoff
        return delta >= -15 * 60 && delta <= 165 * 60
    }
}
