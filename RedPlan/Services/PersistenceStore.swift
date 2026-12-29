import Foundation

/// Lưu trữ cục bộ dữ liệu công việc, bộ nhớ đệm lịch thi đấu MU và cài đặt trên iPhone.
public final class PersistenceStore {
    public static let shared = PersistenceStore()

    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private var appDirectory: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let dir = base.appendingPathComponent("RedPlan", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var tasksURL: URL { appDirectory.appendingPathComponent("tasks.json") }
    private var matchesURL: URL { appDirectory.appendingPathComponent("matches_cache.json") }
    private var settingsURL: URL { appDirectory.appendingPathComponent("settings.json") }
    private var standingsURL: URL { appDirectory.appendingPathComponent("standings_cache.json") }
    private var squadURL: URL { appDirectory.appendingPathComponent("squad_cache.json") }

    private init() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    // MARK: - Tasks

    public func loadTasks() -> [PlanTask]? {
        guard fileManager.fileExists(atPath: tasksURL.path),
              let data = try? Data(contentsOf: tasksURL),
              let tasks = try? decoder.decode([PlanTask].self, from: data) else {
            return nil
        }
        return tasks
    }

    public func saveTasks(_ tasks: [PlanTask]) {
        guard let data = try? encoder.encode(tasks) else { return }
        try? data.write(to: tasksURL, options: [.atomic])
    }

    // MARK: - Matches Cache

    public func loadCachedMatches() -> [FootballMatch] {
        guard fileManager.fileExists(atPath: matchesURL.path),
              let data = try? Data(contentsOf: matchesURL),
              let matches = try? decoder.decode([FootballMatch].self, from: data) else {
            return []
        }
        return matches.filter { MatchFilter.isValidManUtdMensMatch($0) }
    }

    public func saveCachedMatches(_ matches: [FootballMatch]) {
        let realOnly = matches.filter { $0.source != "demo" }
        guard let data = try? encoder.encode(realOnly) else { return }
        try? data.write(to: matchesURL, options: [.atomic])
    }

    // MARK: - Settings

    public func loadSettings() -> ScheduleSettings {
        guard fileManager.fileExists(atPath: settingsURL.path),
              let data = try? Data(contentsOf: settingsURL),
              let settings = try? decoder.decode(ScheduleSettings.self, from: data) else {
            return ScheduleSettings()
        }
        return settings
    }

    public func saveSettings(_ settings: ScheduleSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        try? data.write(to: settingsURL, options: [.atomic])
    }

    // MARK: - Standings & Squad Cache

    public func loadCachedStandings() -> [String: LeagueStandingsTable] {
        guard fileManager.fileExists(atPath: standingsURL.path),
              let data = try? Data(contentsOf: standingsURL),
              let dict = try? decoder.decode([String: LeagueStandingsTable].self, from: data) else {
            return [:]
        }
        return dict
    }

    public func saveCachedStandings(_ tables: [String: LeagueStandingsTable]) {
        guard let data = try? encoder.encode(tables) else { return }
        try? data.write(to: standingsURL, options: [.atomic])
    }

    public func loadCachedSquad() -> [SquadPlayer] {
        guard fileManager.fileExists(atPath: squadURL.path),
              let data = try? Data(contentsOf: squadURL),
              let squad = try? decoder.decode([SquadPlayer].self, from: data) else {
            return []
        }
        return squad
    }

    public func saveCachedSquad(_ squad: [SquadPlayer]) {
        guard let data = try? encoder.encode(squad) else { return }
        try? data.write(to: squadURL, options: [.atomic])
    }
}
