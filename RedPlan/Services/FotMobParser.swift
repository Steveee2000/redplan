import Foundation

/// Bộ phân tích JSON mở rộng theo chuẩn FotMob cho ESPN Soccer API:
/// - Đội hình ra sân & sơ đồ chiến thuật (Match Lineups + Pitch Formation + Bench + Thống kê cầu thủ)
/// - Tường thuật trực tiếp từng phút (Live Commentary) & Phong độ 5 trận gần nhất (Form Guide)
/// - Bảng xếp hạng các giải đấu nam (Premier League, UEFA Champions League, Europa League, Conference League)
/// - Đội hình mùa giải đội nam Manchester United (Squad + Top Scorers / Assists)
/// - Tin tức mới nhất về Manchester United
public enum FotMobParser {

    // MARK: - Summary Extras DTOs (Rosters, Commentary, Last 5 Games, Attendance)

    private struct SummaryExtrasDTO: Decodable {
        let rosters: [MatchRosterTeamDTO]?
        let commentary: [CommentaryDTO]?
        let lastFiveGames: [LastFiveTeamDTO]?
        let gameInfo: GameInfoExtraDTO?
    }

    private struct GameInfoExtraDTO: Decodable {
        let attendance: Int?
    }

    private struct MatchRosterTeamDTO: Decodable {
        let homeAway: String?
        let formation: String?
        let team: SimpleTeamDTO?
        let roster: [RosterPlayerEntryDTO]?
    }

    private struct SimpleTeamDTO: Decodable {
        let id: String?
        let displayName: String?
        let shortDisplayName: String?
        let name: String?
        let abbreviation: String?
        let logo: String?
        let logos: [SimpleLogoDTO]?
    }

    private struct SimpleLogoDTO: Decodable {
        let href: String?
    }

    private struct RosterPlayerEntryDTO: Decodable {
        let starter: Bool?
        let subbedIn: Bool?
        let subbedOut: Bool?
        let jersey: String?
        let formationPlace: FlexibleInt?
        let athlete: RosterAthleteDTO?
        let position: PositionDTO?
        let stats: [PlayerMatchStatDTO]?
    }

    private struct RosterAthleteDTO: Decodable {
        let id: String?
        let displayName: String?
        let shortName: String?
    }

    private struct PositionDTO: Decodable {
        let name: String?
        let abbreviation: String?
    }

    private struct PlayerMatchStatDTO: Decodable {
        let name: String?
        let value: Double?
        let displayValue: String?
    }

    private struct CommentaryDTO: Decodable {
        let id: String?
        let text: String?
        let time: TimeValDTO?
    }

    private struct TimeValDTO: Decodable {
        let displayValue: String?
    }

    private struct LastFiveTeamDTO: Decodable {
        let team: SimpleTeamDTO?
        let events: [LastFiveEventDTO]?
    }

    private struct LastFiveEventDTO: Decodable {
        let id: String?
        let atVs: String?
        let score: String?
        let gameResult: String?
        let opponent: SimpleTeamDTO?
        let opponentLogo: String?
    }

    // MARK: - Standings DTOs

    private struct StandingsResponseDTO: Decodable {
        let name: String?
        let children: [StandingsGroupDTO]?
        let standings: StandingsContainerDTO?
    }

    private struct StandingsGroupDTO: Decodable {
        let name: String?
        let standings: StandingsContainerDTO?
    }

    private struct StandingsContainerDTO: Decodable {
        let seasonDisplayName: String?
        let entries: [StandingsEntryDTO]?
    }

    private struct StandingsEntryDTO: Decodable {
        let team: SimpleTeamDTO?
        let note: StandingNoteDTO?
        let stats: [StandingStatDTO]?
    }

    private struct StandingNoteDTO: Decodable {
        let color: String?
        let description: String?
    }

    private struct StandingStatDTO: Decodable {
        let name: String?
        let value: Double?
        let displayValue: String?
    }

    // MARK: - Squad Roster DTOs

    private struct SquadResponseDTO: Decodable {
        let athletes: [SquadAthleteDTO]?
    }

    private struct SquadAthleteDTO: Decodable {
        let id: String?
        let displayName: String?
        let fullName: String?
        let jersey: String?
        let age: Int?
        let citizenship: String?
        let displayHeight: String?
        let headshot: SimpleLogoDTO?
        let position: PositionDTO?
        let statistics: SquadStatsWrapperDTO?
    }

    private struct SquadStatsWrapperDTO: Decodable {
        let splits: SquadSplitsDTO?
    }

    private struct SquadSplitsDTO: Decodable {
        let categories: [SquadStatCategoryDTO]?
    }

    private struct SquadStatCategoryDTO: Decodable {
        let name: String?
        let stats: [PlayerMatchStatDTO]?
    }

    // MARK: - News DTOs

    private struct NewsResponseDTO: Decodable {
        let articles: [NewsArticleDTO]?
    }

    private struct NewsArticleDTO: Decodable {
        let dataSourceIdentifier: String?
        let id: FlexibleInt?
        let headline: String?
        let description: String?
        let published: String?
        let images: [NewsImageDTO]?
        let links: NewsLinksDTO?
    }

    private struct NewsImageDTO: Decodable {
        let url: String?
    }

    private struct NewsLinksDTO: Decodable {
        let web: NewsWebLinkDTO?
    }

    private struct NewsWebLinkDTO: Decodable {
        let href: String?
    }

    // MARK: - Flexible Int Helper (ESPN đôi khi trả String hoặc Int cho formationPlace / id)

    private struct FlexibleInt: Decodable {
        let value: Int?

        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let i = try? c.decode(Int.self) {
                self.value = i
            } else if let s = try? c.decode(String.self) {
                self.value = Int(s.trimmingCharacters(in: .whitespaces))
            } else if let d = try? c.decode(Double.self) {
                self.value = Int(d.rounded())
            } else {
                self.value = nil
            }
        }
    }

    // MARK: - 1. Enrich Match Summary with Lineups, Commentary, Form Guide & Attendance

    public static func applySummaryExtras(data: Data, onto match: FootballMatch) -> FootballMatch {
        guard let extras = try? JSONDecoder().decode(SummaryExtrasDTO.self, from: data) else {
            return match
        }
        var updated = match

        if let att = extras.gameInfo?.attendance, att > 0 {
            updated.attendance = att
        }

        // Parse Đội hình ra sân & dự bị
        if let rosters = extras.rosters, !rosters.isEmpty {
            for r in rosters {
                let isHome = (r.homeAway?.lowercased() == "home") || (r.team?.id == match.homeTeam.id)
                let teamName = r.team?.displayName ?? r.team?.name ?? (isHome ? match.homeTeam.name : match.awayTeam.name)
                let isMU = (r.team?.id == "360") || teamName.lowercased().contains("manchester united")
                let formation = (r.formation?.isEmpty == false) ? r.formation! : "4-2-3-1"

                var starters: [MatchLineupPlayer] = []
                var subs: [MatchLineupPlayer] = []

                for (idx, p) in (r.roster ?? []).enumerated() {
                    let statMap = Dictionary(uniqueKeysWithValues: (p.stats ?? []).compactMap { s -> (String, Double)? in
                        guard let name = s.name else { return nil }
                        let val = s.value ?? Double(s.displayValue ?? "") ?? 0
                        return (name, val)
                    })

                    let goals = Int((statMap["totalGoals"] ?? 0).rounded())
                    let assists = Int((statMap["goalAssists"] ?? 0).rounded())
                    let shots = Int((statMap["totalShots"] ?? 0).rounded())
                    let sot = Int((statMap["shotsOnTarget"] ?? 0).rounded())
                    let saves = Int((statMap["saves"] ?? 0).rounded())
                    let yc = Int((statMap["yellowCards"] ?? 0).rounded())
                    let rc = Int((statMap["redCards"] ?? 0).rounded())
                    let fc = Int((statMap["foulsCommitted"] ?? 0).rounded())
                    let fa = Int((statMap["foulsSuffered"] ?? 0).rounded())
                    let appearances = Int((statMap["appearances"] ?? 0).rounded())

                    let isStarter = p.starter ?? false
                    let isSubIn = p.subbedIn ?? false
                    let played = isStarter || isSubIn || appearances > 0

                    // Tính điểm chấm cầu thủ chuẩn FotMob (6.0 - 9.8) dựa trên đóng góp thực tế
                    let rating: Double? = played ? computePerformanceRating(
                        goals: goals,
                        assists: assists,
                        shotsOnTarget: sot,
                        saves: saves,
                        yellowCards: yc,
                        redCards: rc,
                        foulsSuffered: fa,
                        foulsCommitted: fc,
                        isStarter: isStarter
                    ) : nil

                    let player = MatchLineupPlayer(
                        id: p.athlete?.id ?? "p-\(idx)-\(p.jersey ?? "0")",
                        name: p.athlete?.displayName ?? "Cầu thủ",
                        shortName: p.athlete?.shortName ?? p.athlete?.displayName ?? "Cầu thủ",
                        jersey: p.jersey ?? "",
                        positionAbbr: p.position?.abbreviation ?? (isStarter ? "" : "SUB"),
                        starter: isStarter,
                        formationPlace: p.formationPlace?.value ?? (isStarter ? idx + 1 : 0),
                        subbedIn: isSubIn,
                        subbedOut: p.subbedOut ?? false,
                        goals: goals,
                        assists: assists,
                        shots: shots,
                        shotsOnTarget: sot,
                        saves: saves,
                        yellowCards: yc,
                        redCards: rc,
                        foulsCommitted: fc,
                        foulsSuffered: fa,
                        rating: rating
                    )

                    if isStarter {
                        starters.append(player)
                    } else {
                        subs.append(player)
                    }
                }

                let lineup = TeamLineup(
                    id: r.team?.id ?? (isHome ? "home-lineup" : "away-lineup"),
                    teamName: teamName,
                    isHome: isHome,
                    isManUtd: isMU,
                    formation: formation,
                    starters: starters,
                    substitutes: subs
                )

                if isHome {
                    updated.homeLineup = lineup
                } else {
                    updated.awayLineup = lineup
                }
            }
        }

        // Parse Tường thuật trực tiếp từng phút
        if let rawComm = extras.commentary, !rawComm.isEmpty {
            let items: [MatchCommentaryItem] = rawComm.enumerated().compactMap { idx, c in
                let text = (c.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return nil }
                let lower = text.lowercased()
                let isHighlight = lower.contains("goal!") || lower.contains("red card") || lower.contains("penalty") || lower.contains("yellow card") || lower.contains("half ends") || lower.contains("match ends")
                return MatchCommentaryItem(
                    id: c.id ?? "comm-\(idx)",
                    minute: c.time?.displayValue ?? "",
                    text: text,
                    isHighlight: isHighlight
                )
            }
            if !items.isEmpty {
                // Đảo ngược để diễn biến mới nhất nằm trên cùng giống FotMob
                updated.commentary = items.reversed()
            }
        }

        // Parse Phong độ 5 trận gần nhất (Form Guide)
        if let l5 = extras.lastFiveGames, !l5.isEmpty {
            let guides: [TeamFormGuide] = l5.compactMap { group in
                let tName = group.team?.displayName ?? group.team?.name ?? ""
                guard !tName.isEmpty else { return nil }
                let isMU = (group.team?.id == "360") || tName.lowercased().contains("manchester united")
                let recent: [RecentFormMatch] = (group.events ?? []).prefix(5).enumerated().map { idx, ev in
                    RecentFormMatch(
                        id: ev.id ?? "l5-\(idx)",
                        opponentAbbr: ev.opponent?.abbreviation ?? "OPP",
                        opponentName: ev.opponent?.displayName ?? "Đối thủ",
                        opponentLogoURL: ev.opponentLogo ?? ev.opponent?.logo ?? ev.opponent?.logos?.first?.href,
                        scoreText: ev.score ?? "-",
                        resultCode: (ev.gameResult ?? "D").uppercased(),
                        isHome: (ev.atVs ?? "vs").lowercased() == "vs"
                    )
                }
                return TeamFormGuide(
                    id: group.team?.id ?? tName,
                    teamName: tName,
                    isManUtd: isMU,
                    recentMatches: recent
                )
            }
            if !guides.isEmpty {
                updated.formGuides = guides
            }
        }

        return updated
    }

    private static func computePerformanceRating(
        goals: Int,
        assists: Int,
        shotsOnTarget: Int,
        saves: Int,
        yellowCards: Int,
        redCards: Int,
        foulsSuffered: Int,
        foulsCommitted: Int,
        isStarter: Bool
    ) -> Double {
        var score = isStarter ? 6.4 : 6.1
        score += Double(goals) * 1.15
        score += Double(assists) * 0.75
        score += Double(min(shotsOnTarget, 4)) * 0.22
        score += Double(min(saves, 6)) * 0.28
        score += Double(min(foulsSuffered, 4)) * 0.1
        score -= Double(yellowCards) * 0.35
        score -= Double(redCards) * 1.8
        score -= Double(max(0, foulsCommitted - 2)) * 0.12
        return min(9.8, max(4.2, (score * 10).rounded() / 10.0))
    }

    // MARK: - 2. Parse League Standings (Bảng xếp hạng)

    public static func parseStandings(data: Data, leagueSlug: String, now: Date = Date()) throws -> LeagueStandingsTable {
        if MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: leagueSlug, leagueName: leagueSlug) {
            return LeagueStandingsTable(leagueSlug: leagueSlug, leagueName: "", entries: [], lastUpdated: now)
        }

        let response = try JSONDecoder().decode(StandingsResponseDTO.self, from: data)
        let container = response.children?.first?.standings ?? response.standings
        let rawEntries = container?.entries ?? []

        var entries: [StandingEntry] = []
        for (idx, item) in rawEntries.enumerated() {
            guard let team = item.team else { continue }
            let teamName = team.displayName ?? team.name ?? "CLB"
            if MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: leagueSlug, leagueName: response.name ?? "", homeTeamName: teamName) {
                continue
            }

            let statMap = Dictionary(uniqueKeysWithValues: (item.stats ?? []).compactMap { s -> (String, Double)? in
                guard let name = s.name else { return nil }
                if let v = s.value { return (name, v) }
                if let dv = s.displayValue, let parsed = Double(dv.replacingOccurrences(of: "+", with: "")) {
                    return (name, parsed)
                }
                return nil
            })

            let rank = Int((statMap["rank"] ?? Double(idx + 1)).rounded())
            let played = Int((statMap["gamesPlayed"] ?? 0).rounded())
            let wins = Int((statMap["wins"] ?? 0).rounded())
            let draws = Int((statMap["ties"] ?? 0).rounded())
            let losses = Int((statMap["losses"] ?? 0).rounded())
            let gf = Int((statMap["pointsFor"] ?? 0).rounded())
            let ga = Int((statMap["pointsAgainst"] ?? 0).rounded())
            let gd = Int((statMap["pointDifferential"] ?? Double(gf - ga)).rounded())
            let pts = Int((statMap["points"] ?? 0).rounded())

            entries.append(StandingEntry(
                id: "\(leagueSlug)-\(team.id ?? "\(idx)")",
                rank: rank,
                teamId: team.id ?? "\(idx)",
                teamName: teamName,
                shortName: team.shortDisplayName ?? teamName,
                abbreviation: team.abbreviation ?? String(teamName.prefix(3)).uppercased(),
                logoURLString: team.logos?.first?.href ?? team.logo,
                played: played,
                wins: wins,
                draws: draws,
                losses: losses,
                goalsFor: gf,
                goalsAgainst: ga,
                goalDifference: gd,
                points: pts,
                zoneDescription: item.note?.description,
                zoneColorHex: item.note?.color
            ))
        }

        entries.sort { a, b in
            if a.rank != b.rank { return a.rank < b.rank }
            if a.points != b.points { return a.points > b.points }
            return a.goalDifference > b.goalDifference
        }

        let viName = MatchFilter.vietnameseCompetitionName(slug: leagueSlug, fallback: response.name ?? leagueSlug)
        return LeagueStandingsTable(
            leagueSlug: leagueSlug,
            leagueName: viName,
            seasonName: container?.seasonDisplayName ?? "2026-27",
            entries: entries,
            lastUpdated: now
        )
    }

    // MARK: - 3. Parse Manchester United Men's Squad Roster

    public static func parseSquadRoster(data: Data) throws -> [SquadPlayer] {
        let response = try JSONDecoder().decode(SquadResponseDTO.self, from: data)
        guard let athletes = response.athletes else { return [] }

        var players: [SquadPlayer] = []
        for (idx, a) in athletes.enumerated() {
            let name = a.displayName ?? a.fullName ?? "Cầu thủ"
            let posName = a.position?.name ?? ""
            let posAbbr = (a.position?.abbreviation ?? "").uppercased()
            let group = mapPositionGroup(name: posName, abbr: posAbbr)

            var statMap: [String: Int] = [:]
            for cat in a.statistics?.splits?.categories ?? [] {
                for s in cat.stats ?? [] {
                    guard let sName = s.name else { continue }
                    let val = Int((s.value ?? Double(s.displayValue ?? "") ?? 0).rounded())
                    statMap[sName] = val
                }
            }

            players.append(SquadPlayer(
                id: a.id ?? "sq-\(idx)-\(name)",
                name: name,
                jersey: a.jersey ?? "-",
                positionGroup: group,
                positionDetail: vietnamesePosition(name: posName, group: group),
                age: a.age,
                citizenship: a.citizenship ?? "",
                heightDisplay: a.displayHeight ?? "",
                headshotURLString: a.headshot?.href,
                appearances: statMap["appearances"] ?? 0,
                subIns: statMap["subIns"] ?? 0,
                goals: statMap["totalGoals"] ?? 0,
                assists: statMap["goalAssists"] ?? 0,
                shots: statMap["totalShots"] ?? 0,
                shotsOnTarget: statMap["shotsOnTarget"] ?? 0,
                saves: statMap["saves"] ?? 0,
                yellowCards: statMap["yellowCards"] ?? 0,
                redCards: statMap["redCards"] ?? 0,
                foulsCommitted: statMap["foulsCommitted"] ?? 0
            ))
        }

        return players.sorted { a, b in
            if a.positionGroup.sortOrder != b.positionGroup.sortOrder {
                return a.positionGroup.sortOrder < b.positionGroup.sortOrder
            }
            return a.jerseyNumberInt < b.jerseyNumberInt
        }
    }

    private static func mapPositionGroup(name: String, abbr: String) -> SquadPositionGroup {
        let lower = name.lowercased()
        if abbr == "G" || abbr == "GK" || lower.contains("goalkeeper") { return .goalkeeper }
        if abbr == "D" || abbr.contains("B") || lower.contains("defender") || lower.contains("back") { return .defender }
        if abbr == "M" || abbr.contains("M") || lower.contains("midfield") { return .midfielder }
        if abbr == "F" || abbr == "ST" || abbr == "W" || lower.contains("forward") || lower.contains("striker") || lower.contains("wing") { return .forward }
        return .midfielder
    }

    private static func vietnamesePosition(name: String, group: SquadPositionGroup) -> String {
        let lower = name.lowercased()
        if lower.contains("goalkeeper") { return "Thủ môn" }
        if lower.contains("defender") { return "Hậu vệ" }
        if lower.contains("midfielder") { return "Tiền vệ" }
        if lower.contains("forward") || lower.contains("striker") { return "Tiền đạo" }
        return group.rawValue
    }

    // MARK: - 4. Parse Manchester United Men's News

    public static func parseClubNews(data: Data) throws -> [ClubNewsItem] {
        let response = try JSONDecoder().decode(NewsResponseDTO.self, from: data)
        guard let articles = response.articles else { return [] }

        return articles.enumerated().compactMap { idx, item in
            let headline = (item.headline ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !headline.isEmpty else { return nil }
            let summary = (item.description ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            // Loại bỏ tin bóng đá nữ để đồng nhất quy tắc trừ giải nữ
            if MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "", leagueName: "", eventName: "\(headline) \(summary)") {
                return nil
            }

            return ClubNewsItem(
                id: item.dataSourceIdentifier ?? item.id?.value.map(String.init) ?? "news-\(idx)",
                headline: headline,
                summary: summary,
                publishedDate: item.published.flatMap { ESPNParser.parseDate($0) },
                imageURLString: item.images?.first?.url,
                articleURLString: item.links?.web?.href
            )
        }
    }
}
