import Foundation

/// Bộ phân tích JSON cho ESPN Soccer API (nguồn chính - thời gian thực) và TheSportsDB (nguồn dự phòng).
public enum ESPNParser {

    // MARK: - Flexible Score Value (ESPN trả về Object trong /schedule và String trong /summary)

    struct FlexibleScore: Decodable {
        let intValue: Int?

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let str = try? container.decode(String.self) {
                self.intValue = Int(str.trimmingCharacters(in: .whitespaces))
                return
            }
            if let num = try? container.decode(Double.self) {
                self.intValue = Int(num.rounded())
                return
            }
            if let intNum = try? container.decode(Int.self) {
                self.intValue = intNum
                return
            }
            struct ScoreObject: Decodable {
                let value: Double?
                let displayValue: String?
            }
            if let obj = try? container.decode(ScoreObject.self) {
                if let dv = obj.displayValue, let parsed = Int(dv.trimmingCharacters(in: .whitespaces)) {
                    self.intValue = parsed
                } else if let v = obj.value {
                    self.intValue = Int(v.rounded())
                } else {
                    self.intValue = nil
                }
                return
            }
            self.intValue = nil
        }
    }

    // MARK: - Schedule DTOs

    struct ScheduleResponse: Decodable {
        let events: [ScheduleEvent]?
    }

    struct ScheduleEvent: Decodable {
        let id: String
        let date: String
        let name: String?
        let shortName: String?
        let season: SeasonDTO?
        let seasonType: SeasonTypeDTO?
        let league: LeagueDTO?
        let competitions: [CompetitionDTO]?
    }

    struct SeasonDTO: Decodable {
        let displayName: String?
    }

    struct SeasonTypeDTO: Decodable {
        let name: String?
    }

    struct LeagueDTO: Decodable {
        let id: String?
        let name: String?
        let shortName: String?
        let slug: String?
    }

    struct CompetitionDTO: Decodable {
        let id: String?
        let date: String?
        let venue: VenueDTO?
        let competitors: [CompetitorDTO]?
        let status: StatusDTO?
        let details: [HeaderDetailDTO]?
    }

    struct VenueDTO: Decodable {
        let fullName: String?
        let address: VenueAddressDTO?
    }

    struct VenueAddressDTO: Decodable {
        let city: String?
        let country: String?
    }

    struct CompetitorDTO: Decodable {
        let id: String?
        let homeAway: String?
        let score: FlexibleScore?
        let team: TeamDTO?
    }

    struct TeamDTO: Decodable {
        let id: String?
        let displayName: String?
        let shortDisplayName: String?
        let name: String?
        let abbreviation: String?
        let logos: [LogoDTO]?
    }

    struct LogoDTO: Decodable {
        let href: String?
    }

    struct StatusDTO: Decodable {
        let clock: Double?
        let displayClock: String?
        let type: StatusTypeDTO?
    }

    struct StatusTypeDTO: Decodable {
        let name: String?
        let state: String?
        let completed: Bool?
        let description: String?
        let detail: String?
        let shortDetail: String?
    }

    // MARK: - Summary DTOs (Live score, goals, cards, boxscore stats)

    struct SummaryResponse: Decodable {
        let header: SummaryHeaderDTO?
        let boxscore: BoxscoreDTO?
        let keyEvents: [KeyEventDTO]?
        let gameInfo: GameInfoDTO?
    }

    struct SummaryHeaderDTO: Decodable {
        let league: LeagueDTO?
        let competitions: [CompetitionDTO]?
    }

    struct GameInfoDTO: Decodable {
        let venue: VenueDTO?
    }

    struct HeaderDetailDTO: Decodable {
        let clock: ClockValueDTO?
        let scoringPlay: Bool?
        let redCard: Bool?
        let yellowCard: Bool?
        let penaltyKick: Bool?
        let ownGoal: Bool?
        let team: TeamDTO?
        let participants: [ParticipantDTO]?
    }

    struct ClockValueDTO: Decodable {
        let displayValue: String?
    }

    struct ParticipantDTO: Decodable {
        let athlete: AthleteDTO?
    }

    struct AthleteDTO: Decodable {
        let displayName: String?
        let shortName: String?
    }

    struct KeyEventDTO: Decodable {
        let id: String?
        let text: String?
        let scoringPlay: Bool?
        let clock: ClockValueDTO?
        let type: KeyEventTypeDTO?
        let team: TeamDTO?
        let participants: [ParticipantDTO]?
    }

    struct KeyEventTypeDTO: Decodable {
        let text: String?
    }

    struct BoxscoreDTO: Decodable {
        let teams: [BoxscoreTeamDTO]?
    }

    struct BoxscoreTeamDTO: Decodable {
        let homeAway: String?
        let team: TeamDTO?
        let statistics: [BoxscoreStatDTO]?
    }

    struct BoxscoreStatDTO: Decodable {
        let name: String?
        let label: String?
        let displayValue: String?
    }

    // MARK: - TheSportsDB Fallback DTOs

    struct SportsDBNextResponse: Decodable {
        let events: [SportsDBEvent]?
    }

    struct SportsDBLastResponse: Decodable {
        let results: [SportsDBEvent]?
    }

    struct SportsDBEvent: Decodable {
        let idEvent: String?
        let strEvent: String?
        let strLeague: String?
        let strSeason: String?
        let intRound: String?
        let strHomeTeam: String?
        let strAwayTeam: String?
        let intHomeScore: String?
        let intAwayScore: String?
        let strTimestamp: String?
        let dateEvent: String?
        let strTime: String?
        let strVenue: String?
        let strStatus: String?
        let strHomeTeamBadge: String?
        let strAwayTeamBadge: String?
        let idHomeTeam: String?
        let idAwayTeam: String?
    }

    // MARK: - Date Parsing (hỗ trợ cả ISO8601 có và không có giây)

    public static func parseDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let isoWithFractional = ISO8601DateFormatter()
        isoWithFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = isoWithFractional.date(from: trimmed) { return d }

        let isoStandard = ISO8601DateFormatter()
        isoStandard.formatOptions = [.withInternetDateTime]
        if let d = isoStandard.date(from: trimmed) { return d }

        let formats = [
            "yyyy-MM-dd'T'HH:mmZ",
            "yyyy-MM-dd'T'HH:mm'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        for fmt in formats {
            formatter.dateFormat = fmt
            if let d = formatter.date(from: trimmed) { return d }
        }
        return nil
    }

    // MARK: - Status Mapping

    static func mapStatus(_ status: StatusDTO?) -> (MatchStatus, String) {
        let name = (status?.type?.name ?? "").uppercased()
        let state = (status?.type?.state ?? "").lowercased()
        let completed = status?.type?.completed ?? false
        let rawClock = status?.displayClock ?? status?.type?.shortDetail ?? ""

        if name.contains("POSTPONED") { return (.postponed, "Hoãn") }
        if name.contains("CANCEL") || name.contains("ABANDON") { return (.cancelled, "Hủy") }
        if name.contains("HALFTIME") || rawClock.uppercased() == "HT" {
            return (.halftime, "HT")
        }
        if state == "in" || name.contains("IN_PROGRESS") || name.contains("FIRST_HALF") || name.contains("SECOND_HALF") || name.contains("EXTRA_TIME") || name.contains("PENALTY") {
            let clock = rawClock.isEmpty ? "LIVE" : rawClock
            return (.live, clock)
        }
        if state == "post" || completed || name.contains("FINAL") || name.contains("FULL_TIME") {
            return (.finished, "FT")
        }
        return (.scheduled, "")
    }

    // MARK: - Parse ESPN Schedule

    public static func parseSchedule(data: Data, now: Date = Date()) throws -> [FootballMatch] {
        let response = try JSONDecoder().decode(ScheduleResponse.self, from: data)
        guard let events = response.events else { return [] }

        var matches: [FootballMatch] = []
        for event in events {
            guard let comp = event.competitions?.first,
                  let competitors = comp.competitors,
                  competitors.count >= 2 else { continue }

            let leagueSlug = event.league?.slug ?? "soccer"
            let leagueName = event.league?.name ?? event.season?.displayName ?? "Bóng đá"
            let seasonName = event.season?.displayName ?? ""
            let roundName = event.seasonType?.name

            let homeComp = competitors.first(where: { $0.homeAway?.lowercased() == "home" }) ?? competitors[0]
            let awayComp = competitors.first(where: { $0.homeAway?.lowercased() == "away" }) ?? competitors[1]

            let homeTeam = mapTeam(homeComp)
            let awayTeam = mapTeam(awayComp)

            if MatchFilter.isExcludedWomensOrYouthMatch(
                leagueSlug: leagueSlug,
                leagueName: leagueName,
                seasonName: seasonName,
                eventName: event.name ?? "",
                homeTeamName: homeTeam.name,
                awayTeamName: awayTeam.name
            ) {
                continue
            }

            guard let kickoff = parseDate(comp.date ?? event.date) else { continue }
            let (status, clock) = mapStatus(comp.status)

            let match = FootballMatch(
                id: event.id,
                source: "espn",
                competitionSlug: leagueSlug,
                competitionName: leagueName,
                roundName: roundName,
                kickoffDate: kickoff,
                homeTeam: homeTeam,
                awayTeam: awayTeam,
                homeScore: status == .scheduled ? nil : homeComp.score?.intValue,
                awayScore: status == .scheduled ? nil : awayComp.score?.intValue,
                status: status,
                clockDisplay: clock,
                venueName: comp.venue?.fullName ?? "",
                venueCity: comp.venue?.address?.city ?? "",
                events: [],
                stats: [],
                lastUpdated: now
            )

            if MatchFilter.isValidManUtdMensMatch(match) {
                matches.append(match)
            }
        }
        return matches
    }

    // MARK: - Parse ESPN Live Summary (cập nhật tỷ số, phút, bàn thắng, thẻ phạt, thống kê)

    public static func applySummary(data: Data, onto existing: FootballMatch, now: Date = Date()) throws -> FootballMatch {
        let summary = try JSONDecoder().decode(SummaryResponse.self, from: data)
        var updated = existing
        updated.lastUpdated = now

        if let comp = summary.header?.competitions?.first {
            let (status, clock) = mapStatus(comp.status)
            updated.status = status
            if !clock.isEmpty || status == .finished || status == .halftime {
                updated.clockDisplay = clock
            }

            if let competitors = comp.competitors, competitors.count >= 2 {
                let homeComp = competitors.first(where: { $0.homeAway?.lowercased() == "home" }) ?? competitors[0]
                let awayComp = competitors.first(where: { $0.homeAway?.lowercased() == "away" }) ?? competitors[1]
                if status != .scheduled {
                    updated.homeScore = homeComp.score?.intValue ?? updated.homeScore
                    updated.awayScore = awayComp.score?.intValue ?? updated.awayScore
                }
            }

            // Parse bàn thắng & thẻ đỏ từ header details
            var parsedEvents: [MatchEventItem] = []
            if let details = comp.details, !details.isEmpty {
                for (idx, detail) in details.enumerated() {
                    let minute = detail.clock?.displayValue ?? ""
                    let teamName = detail.team?.displayName ?? detail.team?.name ?? ""
                    let isMU = (detail.team?.id == "360") || teamName.lowercased().contains("manchester united")
                    let primaryPlayer = detail.participants?.first?.athlete?.displayName
                        ?? detail.participants?.first?.athlete?.shortName
                        ?? teamName
                    let assistPlayer = (detail.participants?.count ?? 0) > 1
                        ? detail.participants?[1].athlete?.displayName
                        : nil

                    let kind: MatchEventKind
                    var desc = primaryPlayer
                    if detail.ownGoal == true {
                        kind = .ownGoal
                        desc = "\(primaryPlayer) (Phản lưới)"
                    } else if detail.penaltyKick == true {
                        kind = .penalty
                        desc = "\(primaryPlayer) (Penalty)"
                    } else if detail.scoringPlay == true {
                        kind = .goal
                        desc = assistPlayer != nil ? "\(primaryPlayer) (KT: \(assistPlayer!))" : primaryPlayer
                    } else if detail.redCard == true {
                        kind = .redCard
                        desc = "\(primaryPlayer) (Thẻ đỏ)"
                    } else if detail.yellowCard == true {
                        kind = .yellowCard
                        desc = "\(primaryPlayer) (Thẻ vàng)"
                    } else {
                        continue
                    }

                    parsedEvents.append(MatchEventItem(
                        id: "hdr-\(idx)-\(minute)-\(primaryPlayer)",
                        minute: minute,
                        kind: kind,
                        playerName: primaryPlayer,
                        assistName: assistPlayer,
                        teamName: teamName,
                        isManUtd: isMU,
                        detailText: desc
                    ))
                }
            }

            // Bổ sung diễn biến nổi bật từ keyEvents (bàn thắng / thẻ / thay người) nếu có
            if let keyEvents = summary.keyEvents, !keyEvents.isEmpty {
                var keyParsed: [MatchEventItem] = []
                for (idx, ev) in keyEvents.enumerated() {
                    let typeLower = (ev.type?.text ?? "").lowercased()
                    let isGoal = ev.scoringPlay == true || typeLower.contains("goal")
                    let isRed = typeLower.contains("red card")
                    let isYellow = typeLower.contains("yellow card")
                    let isSub = typeLower.contains("substitution")
                    guard isGoal || isRed || isYellow || isSub else { continue }

                    let minute = ev.clock?.displayValue ?? ""
                    let teamName = ev.team?.displayName ?? ev.team?.name ?? ""
                    let isMU = (ev.team?.id == "360") || teamName.lowercased().contains("manchester united")
                    let primary = ev.participants?.first?.athlete?.displayName ?? teamName
                    let secondary = (ev.participants?.count ?? 0) > 1 ? ev.participants?[1].athlete?.displayName : nil

                    let kind: MatchEventKind
                    if typeLower.contains("own goal") { kind = .ownGoal }
                    else if typeLower.contains("penalty") && isGoal { kind = .penalty }
                    else if isGoal { kind = .goal }
                    else if isRed { kind = .redCard }
                    else if isYellow { kind = .yellowCard }
                    else { kind = .substitution }

                    let detail = (ev.text?.isEmpty == false) ? ev.text! : primary
                    keyParsed.append(MatchEventItem(
                        id: ev.id ?? "ke-\(idx)-\(minute)",
                        minute: minute,
                        kind: kind,
                        playerName: primary,
                        assistName: secondary,
                        teamName: teamName,
                        isManUtd: isMU,
                        detailText: detail
                    ))
                }
                if !keyParsed.isEmpty {
                    parsedEvents = keyParsed
                }
            }

            if !parsedEvents.isEmpty {
                updated.events = parsedEvents
            }
        }

        // Parse thống kê trận đấu (Kiểm soát bóng, Dứt điểm, Trúng đích, Phạt góc, Thẻ vàng/đỏ)
        if let teams = summary.boxscore?.teams, teams.count >= 2 {
            let homeStats = (teams.first(where: { $0.homeAway?.lowercased() == "home" }) ?? teams[0]).statistics ?? []
            let awayStats = (teams.first(where: { $0.homeAway?.lowercased() == "away" }) ?? teams[1]).statistics ?? []

            let homeDict = Dictionary(uniqueKeysWithValues: homeStats.compactMap { s -> (String, String)? in
                guard let name = s.name, let val = s.displayValue else { return nil }
                return (name, val)
            })
            let awayDict = Dictionary(uniqueKeysWithValues: awayStats.compactMap { s -> (String, String)? in
                guard let name = s.name, let val = s.displayValue else { return nil }
                return (name, val)
            })

            let wanted: [(key: String, label: String, suffix: String)] = [
                ("possessionPct", "Kiểm soát bóng", "%"),
                ("totalShots", "Tổng cú sút", ""),
                ("shotsOnTarget", "Sút trúng đích", ""),
                ("accuratePasses", "Chuyền chính xác", ""),
                ("totalPasses", "Tổng đường chuyền", ""),
                ("wonCorners", "Phạt góc", ""),
                ("offsides", "Việt vị", ""),
                ("totalTackles", "Tắc bóng", ""),
                ("interceptions", "Đánh chặn", ""),
                ("foulsCommitted", "Phạm lỗi", ""),
                ("yellowCards", "Thẻ vàng", ""),
                ("redCards", "Thẻ đỏ", ""),
                ("saves", "Cứu thua", "")
            ]

            var items: [MatchStatItem] = []
            for item in wanted {
                if let hv = homeDict[item.key], let av = awayDict[item.key] {
                    items.append(MatchStatItem(
                        id: item.key,
                        label: item.label,
                        homeValue: hv + item.suffix,
                        awayValue: av + item.suffix
                    ))
                }
            }
            if !items.isEmpty {
                updated.stats = items
            }
        }

        // Bổ sung đội hình ra sân, tường thuật trực tiếp, phong độ 5 trận & khán giả chuẩn FotMob
        return FotMobParser.applySummaryExtras(data: data, onto: updated)
    }

    // MARK: - Parse TheSportsDB Fallback

    public static func parseTheSportsDB(data: Data, isResults: Bool, now: Date = Date()) throws -> [FootballMatch] {
        let events: [SportsDBEvent]
        if isResults {
            events = try JSONDecoder().decode(SportsDBLastResponse.self, from: data).results ?? []
        } else {
            events = try JSONDecoder().decode(SportsDBNextResponse.self, from: data).events ?? []
        }

        var result: [FootballMatch] = []
        for ev in events {
            guard let id = ev.idEvent,
                  let homeName = ev.strHomeTeam,
                  let awayName = ev.strAwayTeam else { continue }

            let leagueName = ev.strLeague ?? "Football"
            if MatchFilter.isExcludedWomensOrYouthMatch(
                leagueSlug: "",
                leagueName: leagueName,
                seasonName: ev.strSeason ?? "",
                eventName: ev.strEvent ?? "",
                homeTeamName: homeName,
                awayTeamName: awayName
            ) {
                continue
            }

            let rawTimestamp = ev.strTimestamp ?? {
                if let d = ev.dateEvent, let t = ev.strTime { return "\(d)T\(t)Z" }
                return ev.dateEvent ?? ""
            }()
            guard let kickoff = parseDate(rawTimestamp) else { continue }

            let statusRaw = (ev.strStatus ?? "").uppercased()
            let status: MatchStatus
            let clock: String
            if statusRaw.contains("FT") || statusRaw.contains("AET") || statusRaw.contains("PEN") || isResults {
                status = .finished
                clock = "FT"
            } else if statusRaw == "HT" {
                status = .halftime
                clock = "HT"
            } else if statusRaw.contains("1H") || statusRaw.contains("2H") || statusRaw.contains("LIVE") || statusRaw.contains("'") {
                status = .live
                clock = statusRaw
            } else if statusRaw.contains("PST") || statusRaw.contains("POST") {
                status = .postponed
                clock = "Hoãn"
            } else {
                status = .scheduled
                clock = ""
            }

            let homeTeam = TeamSide(
                id: ev.idHomeTeam ?? homeName,
                name: homeName,
                shortName: shortenTeamName(homeName),
                abbreviation: abbreviate(homeName),
                logoURLString: ev.strHomeTeamBadge
            )
            let awayTeam = TeamSide(
                id: ev.idAwayTeam ?? awayName,
                name: awayName,
                shortName: shortenTeamName(awayName),
                abbreviation: abbreviate(awayName),
                logoURLString: ev.strAwayTeamBadge
            )

            let hScore = ev.intHomeScore.flatMap { Int($0) }
            let aScore = ev.intAwayScore.flatMap { Int($0) }

            let match = FootballMatch(
                id: "tsdb-\(id)",
                source: "thesportsdb",
                competitionSlug: guessSlug(from: leagueName),
                competitionName: leagueName,
                roundName: ev.intRound.map { "Vòng \($0)" },
                kickoffDate: kickoff,
                homeTeam: homeTeam,
                awayTeam: awayTeam,
                homeScore: status == .scheduled ? nil : hScore,
                awayScore: status == .scheduled ? nil : aScore,
                status: status,
                clockDisplay: clock,
                venueName: ev.strVenue ?? "",
                venueCity: "",
                events: [],
                stats: [],
                lastUpdated: now
            )

            if MatchFilter.isValidManUtdMensMatch(match) {
                result.append(match)
            }
        }
        return result
    }

    // MARK: - Private Helpers

    private static func mapTeam(_ comp: CompetitorDTO) -> TeamSide {
        let id = comp.team?.id ?? comp.id ?? UUID().uuidString
        let fullName = comp.team?.displayName ?? comp.team?.name ?? "Unknown"
        let shortName = comp.team?.shortDisplayName ?? shortenTeamName(fullName)
        let abbr = comp.team?.abbreviation ?? abbreviate(fullName)
        let logo = comp.team?.logos?.first?.href
        return TeamSide(id: id, name: fullName, shortName: shortName, abbreviation: abbr, logoURLString: logo)
    }

    private static func shortenTeamName(_ name: String) -> String {
        if name.lowercased().contains("manchester united") { return "Man Utd" }
        if name.lowercased().contains("manchester city") { return "Man City" }
        if name.lowercased().contains("tottenham") { return "Tottenham" }
        if name.lowercased().contains("nottingham forest") { return "Nottm Forest" }
        if name.lowercased().contains("wolverhampton") { return "Wolves" }
        return name
    }

    private static func abbreviate(_ name: String) -> String {
        if name.lowercased().contains("manchester united") { return "MUN" }
        let letters = name.split(separator: " ").compactMap { $0.first }
        if letters.count >= 3 { return String(letters.prefix(3)).uppercased() }
        return String(name.prefix(3)).uppercased()
    }

    private static func guessSlug(from leagueName: String) -> String {
        let lower = leagueName.lowercased()
        if lower.contains("premier league") { return "eng.1" }
        if lower.contains("champions league") { return "uefa.champions" }
        if lower.contains("europa league") { return "uefa.europa" }
        if lower.contains("conference league") { return "uefa.europa.conf" }
        if lower.contains("fa cup") { return "eng.fa" }
        if lower.contains("carabao") || lower.contains("efl cup") { return "eng.league_cup" }
        if lower.contains("community shield") { return "eng.charity" }
        if lower.contains("friendly") { return "club.friendly" }
        return "soccer"
    }
}
