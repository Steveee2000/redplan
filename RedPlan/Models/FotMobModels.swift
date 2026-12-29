import Foundation

// MARK: - Match Lineup & Pitch Formation Models (FotMob-style)

public struct MatchLineupPlayer: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String
    public let jersey: String
    public let positionAbbr: String
    public let starter: Bool
    public let formationPlace: Int
    public let subbedIn: Bool
    public let subbedOut: Bool
    public let goals: Int
    public let assists: Int
    public let shots: Int
    public let shotsOnTarget: Int
    public let saves: Int
    public let yellowCards: Int
    public let redCards: Int
    public let foulsCommitted: Int
    public let foulsSuffered: Int
    public let rating: Double?

    public init(
        id: String,
        name: String,
        shortName: String,
        jersey: String,
        positionAbbr: String,
        starter: Bool,
        formationPlace: Int,
        subbedIn: Bool = false,
        subbedOut: Bool = false,
        goals: Int = 0,
        assists: Int = 0,
        shots: Int = 0,
        shotsOnTarget: Int = 0,
        saves: Int = 0,
        yellowCards: Int = 0,
        redCards: Int = 0,
        foulsCommitted: Int = 0,
        foulsSuffered: Int = 0,
        rating: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.jersey = jersey
        self.positionAbbr = positionAbbr
        self.starter = starter
        self.formationPlace = formationPlace
        self.subbedIn = subbedIn
        self.subbedOut = subbedOut
        self.goals = goals
        self.assists = assists
        self.shots = shots
        self.shotsOnTarget = shotsOnTarget
        self.saves = saves
        self.yellowCards = yellowCards
        self.redCards = redCards
        self.foulsCommitted = foulsCommitted
        self.foulsSuffered = foulsSuffered
        self.rating = rating
    }

    public var displaySurname: String {
        let parts = name.split(separator: " ")
        if parts.count <= 1 { return name }
        return String(parts.last ?? Substring(name))
    }

    public var ratingText: String? {
        guard let r = rating else { return nil }
        return String(format: "%.1f", r)
    }
}

public struct TeamLineup: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let teamName: String
    public let isHome: Bool
    public let isManUtd: Bool
    public let formation: String
    public let starters: [MatchLineupPlayer]
    public let substitutes: [MatchLineupPlayer]

    public init(
        id: String,
        teamName: String,
        isHome: Bool,
        isManUtd: Bool,
        formation: String,
        starters: [MatchLineupPlayer],
        substitutes: [MatchLineupPlayer]
    ) {
        self.id = id
        self.teamName = teamName
        self.isHome = isHome
        self.isManUtd = isManUtd
        self.formation = formation
        self.starters = starters
        self.substitutes = substitutes
    }

    /// Phân chia 11 cầu thủ đá chính thành từng hàng trên sân cỏ theo sơ đồ (VD: "4-2-3-1" -> [1, 4, 2, 3, 1])
    public var pitchRows: [[MatchLineupPlayer]] {
        let ordered = starters.sorted { a, b in
            if a.formationPlace != b.formationPlace {
                return a.formationPlace < b.formationPlace
            }
            return a.jersey < b.jersey
        }
        guard !ordered.isEmpty else { return [] }

        let parsedCounts = formation
            .split(separator: "-")
            .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .filter { $0 > 0 }

        var rowCounts: [Int]
        if !parsedCounts.isEmpty && (1 + parsedCounts.reduce(0, +)) == ordered.count {
            rowCounts = [1] + parsedCounts
        } else if ordered.count == 11 {
            rowCounts = [1, 4, 3, 3]
        } else {
            return [ordered]
        }

        var rows: [[MatchLineupPlayer]] = []
        var cursor = 0
        for count in rowCounts {
            let end = min(ordered.count, cursor + count)
            if cursor < end {
                rows.append(Array(ordered[cursor..<end]))
            }
            cursor = end
        }
        if cursor < ordered.count {
            rows.append(Array(ordered[cursor..<ordered.count]))
        }
        return rows
    }
}

// MARK: - Live Commentary & Team Recent Form (5 matches)

public struct MatchCommentaryItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let minute: String
    public let text: String
    public let isHighlight: Bool

    public init(id: String, minute: String, text: String, isHighlight: Bool = false) {
        self.id = id
        self.minute = minute
        self.text = text
        self.isHighlight = isHighlight
    }
}

public struct RecentFormMatch: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let opponentAbbr: String
    public let opponentName: String
    public let opponentLogoURL: String?
    public let scoreText: String
    public let resultCode: String // "W", "D", "L"
    public let isHome: Bool

    public init(
        id: String,
        opponentAbbr: String,
        opponentName: String,
        opponentLogoURL: String? = nil,
        scoreText: String,
        resultCode: String,
        isHome: Bool
    ) {
        self.id = id
        self.opponentAbbr = opponentAbbr
        self.opponentName = opponentName
        self.opponentLogoURL = opponentLogoURL
        self.scoreText = scoreText
        self.resultCode = resultCode
        self.isHome = isHome
    }
}

public struct TeamFormGuide: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let teamName: String
    public let isManUtd: Bool
    public let recentMatches: [RecentFormMatch]

    public init(id: String, teamName: String, isManUtd: Bool, recentMatches: [RecentFormMatch]) {
        self.id = id
        self.teamName = teamName
        self.isManUtd = isManUtd
        self.recentMatches = recentMatches
    }
}

// MARK: - League Standings (Bảng xếp hạng)

public enum StandingLeague: String, CaseIterable, Identifiable, Codable, Sendable {
    case premierLeague = "eng.1"
    case championsLeague = "uefa.champions"
    case europaLeague = "uefa.europa"
    case conferenceLeague = "uefa.europa.conf"

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .premierLeague: return "Ngoại hạng Anh"
        case .championsLeague: return "Champions League"
        case .europaLeague: return "Europa League"
        case .conferenceLeague: return "Conference League"
        }
    }
}

public struct StandingEntry: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let rank: Int
    public let teamId: String
    public let teamName: String
    public let shortName: String
    public let abbreviation: String
    public let logoURLString: String?
    public let played: Int
    public let wins: Int
    public let draws: Int
    public let losses: Int
    public let goalsFor: Int
    public let goalsAgainst: Int
    public let goalDifference: Int
    public let points: Int
    public let zoneDescription: String?
    public let zoneColorHex: String?

    public init(
        id: String,
        rank: Int,
        teamId: String,
        teamName: String,
        shortName: String,
        abbreviation: String,
        logoURLString: String? = nil,
        played: Int,
        wins: Int,
        draws: Int,
        losses: Int,
        goalsFor: Int,
        goalsAgainst: Int,
        goalDifference: Int,
        points: Int,
        zoneDescription: String? = nil,
        zoneColorHex: String? = nil
    ) {
        self.id = id
        self.rank = rank
        self.teamId = teamId
        self.teamName = teamName
        self.shortName = shortName
        self.abbreviation = abbreviation
        self.logoURLString = logoURLString
        self.played = played
        self.wins = wins
        self.draws = draws
        self.losses = losses
        self.goalsFor = goalsFor
        self.goalsAgainst = goalsAgainst
        self.goalDifference = goalDifference
        self.points = points
        self.zoneDescription = zoneDescription
        self.zoneColorHex = zoneColorHex
    }

    public var isManchesterUnited: Bool {
        teamId == "360" || teamName.lowercased().contains("manchester united")
    }

    public var goalDiffDisplay: String {
        goalDifference > 0 ? "+\(goalDifference)" : "\(goalDifference)"
    }

    public var logoURL: URL? {
        guard let str = logoURLString, !str.isEmpty else { return nil }
        return URL(string: str)
    }

    public var vietnameseZoneDescription: String? {
        guard let raw = zoneDescription?.lowercased(), !raw.isEmpty else { return nil }
        if raw.contains("champions league") || raw.contains("round of 16") {
            return "Dự UEFA Champions League / Vòng 1/8"
        }
        if raw.contains("playoff") || raw.contains("knockout") {
            return "Vòng Play-off loại trực tiếp"
        }
        if raw.contains("europa league") {
            return "Dự UEFA Europa League"
        }
        if raw.contains("conference") {
            return "Dự UEFA Conference League"
        }
        if raw.contains("relegation") {
            return "Nhóm xuống hạng"
        }
        return zoneDescription
    }
}

public struct LeagueStandingsTable: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let leagueSlug: String
    public let leagueName: String
    public let seasonName: String
    public let entries: [StandingEntry]
    public let lastUpdated: Date

    public init(
        leagueSlug: String,
        leagueName: String,
        seasonName: String = "",
        entries: [StandingEntry],
        lastUpdated: Date = Date()
    ) {
        self.id = leagueSlug
        self.leagueSlug = leagueSlug
        self.leagueName = leagueName
        self.seasonName = seasonName
        self.entries = entries
        self.lastUpdated = lastUpdated
    }
}

// MARK: - Manchester United First Team Squad (Đội hình CLB)

public enum SquadPositionGroup: String, CaseIterable, Identifiable, Codable, Sendable {
    case all = "Tất cả"
    case goalkeeper = "Thủ môn"
    case defender = "Hậu vệ"
    case midfielder = "Tiền vệ"
    case forward = "Tiền đạo"

    public var id: String { rawValue }

    public var sortOrder: Int {
        switch self {
        case .goalkeeper: return 0
        case .defender: return 1
        case .midfielder: return 2
        case .forward: return 3
        case .all: return 99
        }
    }
}

public struct SquadPlayer: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let jersey: String
    public let positionGroup: SquadPositionGroup
    public let positionDetail: String
    public let age: Int?
    public let citizenship: String
    public let heightDisplay: String
    public let headshotURLString: String?
    public let appearances: Int
    public let subIns: Int
    public let goals: Int
    public let assists: Int
    public let shots: Int
    public let shotsOnTarget: Int
    public let saves: Int
    public let yellowCards: Int
    public let redCards: Int
    public let foulsCommitted: Int

    public init(
        id: String,
        name: String,
        jersey: String,
        positionGroup: SquadPositionGroup,
        positionDetail: String,
        age: Int? = nil,
        citizenship: String = "",
        heightDisplay: String = "",
        headshotURLString: String? = nil,
        appearances: Int = 0,
        subIns: Int = 0,
        goals: Int = 0,
        assists: Int = 0,
        shots: Int = 0,
        shotsOnTarget: Int = 0,
        saves: Int = 0,
        yellowCards: Int = 0,
        redCards: Int = 0,
        foulsCommitted: Int = 0
    ) {
        self.id = id
        self.name = name
        self.jersey = jersey
        self.positionGroup = positionGroup
        self.positionDetail = positionDetail
        self.age = age
        self.citizenship = citizenship
        self.heightDisplay = heightDisplay
        self.headshotURLString = headshotURLString
        self.appearances = appearances
        self.subIns = subIns
        self.goals = goals
        self.assists = assists
        self.shots = shots
        self.shotsOnTarget = shotsOnTarget
        self.saves = saves
        self.yellowCards = yellowCards
        self.redCards = redCards
        self.foulsCommitted = foulsCommitted
    }

    public var headshotURL: URL? {
        guard let str = headshotURLString, !str.isEmpty else { return nil }
        return URL(string: str)
    }

    public var jerseyNumberInt: Int {
        Int(jersey) ?? 999
    }
}

// MARK: - Manchester United News (Tin tức CLB)

public struct ClubNewsItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let headline: String
    public let summary: String
    public let publishedDate: Date?
    public let imageURLString: String?
    public let articleURLString: String?

    public init(
        id: String,
        headline: String,
        summary: String,
        publishedDate: Date? = nil,
        imageURLString: String? = nil,
        articleURLString: String? = nil
    ) {
        self.id = id
        self.headline = headline
        self.summary = summary
        self.publishedDate = publishedDate
        self.imageURLString = imageURLString
        self.articleURLString = articleURLString
    }

    public var imageURL: URL? {
        guard let str = imageURLString, !str.isEmpty else { return nil }
        return URL(string: str)
    }

    public var articleURL: URL? {
        guard let str = articleURLString, !str.isEmpty else { return nil }
        return URL(string: str)
    }
}
