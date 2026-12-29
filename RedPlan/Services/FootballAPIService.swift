import Foundation

/// Dịch vụ gọi API trực tiếp lịch thi đấu & kết quả thời gian thực của đội nam Manchester United
/// (ESPN Soccer API là nguồn chính - tất cả giải đấu nam, tự động dự phòng sang TheSportsDB + bộ nhớ đệm cục bộ).
public final class FootballAPIService: @unchecked Sendable {
    public static let shared = FootballAPIService()

    private let session: URLSession
    private let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.2 Mobile/15E148 Safari/604.1"

    /// Manchester United Men's First Team ID trên ESPN (chỉ đội nam, tách biệt hoàn toàn đội nữ)
    private let espnManUtdTeamID = "360"
    /// Manchester United Men's First Team ID trên TheSportsDB
    private let sportsDBManUtdTeamID = "133612"

    public init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 15
            config.timeoutIntervalForResource = 25
            config.requestCachePolicy = .reloadIgnoringLocalCacheData
            self.session = URLSession(configuration: config)
        }
    }

    // MARK: - Fetch Full Men's Schedule Across All Competitions

    /// Tải toàn bộ lịch thi đấu sắp tới + trận đang đá + kết quả mùa giải của đội nam Manchester United.
    public func fetchAllManUtdMensMatches() async throws -> [FootballMatch] {
        async let espnFixtures = fetchESPNSchedule(fixturesOnly: true)
        async let espnResults = fetchESPNSchedule(fixturesOnly: false)

        let fixtures = (try? await espnFixtures) ?? []
        let results = (try? await espnResults) ?? []
        let combinedESPN = ScheduleConflictEngine.deduplicateMatches(fixtures + results)

        if !combinedESPN.isEmpty {
            return combinedESPN.sorted { $0.kickoffDate < $1.kickoffDate }
        }

        // Dự phòng sang TheSportsDB nếu ESPN tạm gián đoạn
        async let dbNext = fetchTheSportsDB(isResults: false)
        async let dbLast = fetchTheSportsDB(isResults: true)
        let fallback = ScheduleConflictEngine.deduplicateMatches(((try? await dbNext) ?? []) + ((try? await dbLast) ?? []))
        if !fallback.isEmpty {
            return fallback.sorted { $0.kickoffDate < $1.kickoffDate }
        }

        throw URLError(.cannotLoadFromNetwork)
    }

    // MARK: - Fetch Real-Time Match Summary (Live Score, Clock, Scorers, Stats)

    /// Cập nhật diễn biến & tỷ số theo thời gian thực cho một trận đấu cụ thể.
    public func fetchLiveMatchSummary(for match: FootballMatch) async throws -> FootballMatch {
        guard match.source == "espn" else { return match }
        let leagueSlug = match.competitionSlug.isEmpty ? "eng.1" : match.competitionSlug
        guard let url = URL(string: "https://site.web.api.espn.com/apis/site/v2/sports/soccer/\(leagueSlug)/summary?event=\(match.id)") else {
            return match
        }
        let data = try await get(url: url)
        return try ESPNParser.applySummary(data: data, onto: match)
    }

    // MARK: - FotMob Features: Standings, MU Squad & Club News

    /// Tải bảng xếp hạng của một giải đấu nam (eng.1, uefa.champions, uefa.europa, uefa.europa.conf).
    public func fetchStandings(for leagueSlug: String) async throws -> LeagueStandingsTable {
        guard !MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: leagueSlug, leagueName: leagueSlug) else {
            return LeagueStandingsTable(leagueSlug: leagueSlug, leagueName: "", entries: [])
        }
        guard let url = URL(string: "https://site.web.api.espn.com/apis/v2/sports/soccer/\(leagueSlug)/standings") else {
            throw URLError(.badURL)
        }
        let data = try await get(url: url)
        return try FotMobParser.parseStandings(data: data, leagueSlug: leagueSlug)
    }

    /// Tải toàn bộ đội hình đội 1 nam Manchester United kèm thống kê mùa giải.
    public func fetchManUtdSquad() async throws -> [SquadPlayer] {
        guard let url = URL(string: "https://site.web.api.espn.com/apis/site/v2/sports/soccer/eng.1/teams/\(espnManUtdTeamID)/roster") else {
            throw URLError(.badURL)
        }
        let data = try await get(url: url)
        return try FotMobParser.parseSquadRoster(data: data)
    }

    /// Tải tin tức mới nhất về đội nam Manchester United.
    public func fetchManUtdNews() async throws -> [ClubNewsItem] {
        guard let url = URL(string: "https://site.web.api.espn.com/apis/site/v2/sports/soccer/eng.1/news?team=\(espnManUtdTeamID)") else {
            throw URLError(.badURL)
        }
        let data = try await get(url: url)
        return try FotMobParser.parseClubNews(data: data)
    }

    // MARK: - Private Network Calls

    private func fetchESPNSchedule(fixturesOnly: Bool) async throws -> [FootballMatch] {
        let suffix = fixturesOnly ? "?fixture=true" : ""
        let urlString = "https://site.web.api.espn.com/apis/site/v2/sports/soccer/all/teams/\(espnManUtdTeamID)/schedule\(suffix)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        let data = try await get(url: url)
        return try ESPNParser.parseSchedule(data: data)
    }

    private func fetchTheSportsDB(isResults: Bool) async throws -> [FootballMatch] {
        let endpoint = isResults ? "eventslast.php" : "eventsnext.php"
        let urlString = "https://www.thesportsdb.com/api/v1/json/123/\(endpoint)?id=\(sportsDBManUtdTeamID)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        let data = try await get(url: url)
        return try ESPNParser.parseTheSportsDB(data: data, isResults: isResults)
    }

    private func get(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
