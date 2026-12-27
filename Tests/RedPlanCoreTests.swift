import Foundation

@main
enum RedPlanTestRunner {
    static var passed = 0
    static var failed = 0

    static func expect(_ condition: Bool, _ message: String, file: StaticString = #file, line: UInt = #line) {
        if condition {
            passed += 1
            print("  [PASS] \(message)")
        } else {
            failed += 1
            print("  [FAIL] \(message) (\(file):\(line))")
        }
    }

    static func makeDate(_ iso: String) -> Date {
        guard let d = ESPNParser.parseDate(iso) else {
            fatalError("Invalid test ISO date: \(iso)")
        }
        return d
    }

    static func main() {
        let manUtd = TeamSide(id: "360", name: "Manchester United", shortName: "Man Utd", abbreviation: "MAN")
        let forest = TeamSide(id: "393", name: "Nottingham Forest", shortName: "Nottm Forest", abbreviation: "NFO")
        let chelsea = TeamSide(id: "363", name: "Chelsea", shortName: "Chelsea", abbreviation: "CHE")
        let bayern = TeamSide(id: "132", name: "Bayern Munich", shortName: "Bayern", abbreviation: "MUN")

        print("=== 1. Testing Women's Exclusion & Men's Multi-Competition Filter ===")
        expect(MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.w.1", leagueName: "Barclays Women's Super League"), "Rejects eng.w.1 WSL")
        expect(MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "uefa.wchampions", leagueName: "UEFA Women's Champions League"), "Rejects UWCL")
        expect(MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.fa", leagueName: "FA Cup", homeTeamName: "Manchester United Women", awayTeamName: "Arsenal Women"), "Rejects MU Women even inside generic slug")
        expect(MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "custom", leagueName: "Giải bóng đá nữ Anh", homeTeamName: "Man Utd Nữ", awayTeamName: "Chelsea Nữ"), "Rejects Vietnamese women's league/team")
        expect(MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.pl2", leagueName: "Premier League 2", homeTeamName: "Manchester United U21", awayTeamName: "Liverpool U21"), "Rejects U21 youth squad")

        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.1", leagueName: "English Premier League", homeTeamName: "Manchester United", awayTeamName: "Arsenal"), "Allows Men's Premier League")
        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "uefa.champions", leagueName: "UEFA Champions League", homeTeamName: "Manchester United", awayTeamName: "Bayern Munich"), "Allows Men's Champions League")
        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.fa", leagueName: "English FA Cup", homeTeamName: "Chelsea", awayTeamName: "Manchester United"), "Allows Men's FA Cup")
        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "eng.league_cup", leagueName: "English Carabao Cup", homeTeamName: "Manchester United", awayTeamName: "Newcastle United"), "Allows Men's Carabao Cup")
        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "uefa.europa", leagueName: "UEFA Europa League", homeTeamName: "Manchester United", awayTeamName: "AS Roma"), "Allows Men's Europa League")
        expect(!MatchFilter.isExcludedWomensOrYouthMatch(leagueSlug: "club.friendly", leagueName: "Club Friendly", homeTeamName: "Manchester United", awayTeamName: "Wrexham"), "Allows Men's Club Friendly vs Wrexham")

        print("=== 2. Testing Non-Overlapping Match Watch Blocks (Avoid Clashing Other Matches) ===")
        do {
            let settings = ScheduleSettings(preMatchBufferMinutes: 15, matchDurationMinutes: 120, extraTimeBufferForCups: false)

            let m1 = FootballMatch(
                id: "m1", competitionSlug: "eng.1", competitionName: "Premier League",
                kickoffDate: makeDate("2026-12-27T14:00:00Z"), homeTeam: manUtd, awayTeam: forest
            )
            let m2 = FootballMatch(
                id: "m2", competitionSlug: "eng.fa", competitionName: "FA Cup",
                kickoffDate: makeDate("2026-12-27T16:05:00Z"), homeTeam: chelsea, awayTeam: manUtd
            )
            let blocksA = ScheduleConflictEngine.buildNonOverlappingWatchBlocks(matches: [m1, m2], settings: settings)
            expect(blocksA.count == 2, "Keeps both back-to-back matches")
            expect(blocksA[0].watchEnd <= blocksA[1].watchStart, "Zero overlap between consecutive watch blocks")
            expect(blocksA[1].wasAdjustedToAvoidOtherMatch, "Flags second block as adjusted to avoid clash")

            let friendly = FootballMatch(
                id: "f1", competitionSlug: "club.friendly", competitionName: "Club Friendly",
                kickoffDate: makeDate("2027-01-20T20:00:00Z"), homeTeam: manUtd, awayTeam: forest
            )
            let ucl = FootballMatch(
                id: "ucl1", competitionSlug: "uefa.champions", competitionName: "UEFA Champions League",
                kickoffDate: makeDate("2027-01-20T20:00:00Z"), homeTeam: manUtd, awayTeam: bayern
            )
            let blocksB = ScheduleConflictEngine.buildNonOverlappingWatchBlocks(matches: [friendly, ucl], settings: settings)
            expect(blocksB.count == 1 && blocksB[0].matchId == "ucl1", "Prioritizes UCL over simultaneous lower-priority match")
        }

        print("=== 3. Testing Auto-Shifting Conflicting Tasks & Other Football Matches ===")
        do {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone(secondsFromGMT: 7 * 3600)!

            let settings = ScheduleSettings(
                preMatchBufferMinutes: 15,
                matchDurationMinutes: 120,
                extraTimeBufferForCups: false,
                autoShiftConflictingTasks: true,
                avoidOtherMatchesAutomatically: true,
                dayStartHour: 7,
                dayEndHour: 23
            )

            let muMatch = FootballMatch(
                id: "mu1", competitionSlug: "eng.1", competitionName: "Premier League",
                kickoffDate: makeDate("2026-12-28T12:00:00Z"), homeTeam: manUtd, awayTeam: forest
            )

            let flexTask = PlanTask(
                title: "Họp dự án cuối ngày",
                startDate: makeDate("2026-12-28T12:00:00Z"),
                endDate: makeDate("2026-12-28T13:00:00Z"),
                category: .work,
                priority: .high,
                isFlexible: true
            )

            let otherMatchTask = PlanTask(
                title: "Xem Arsenal vs Chelsea",
                startDate: makeDate("2026-12-28T12:30:00Z"),
                endDate: makeDate("2026-12-28T14:00:00Z"),
                category: .otherMatch,
                priority: .medium,
                isFlexible: true
            )

            let fixedTask = PlanTask(
                title: "Uống thuốc đúng giờ",
                startDate: makeDate("2026-12-28T13:00:00Z"),
                endDate: makeDate("2026-12-28T13:30:00Z"),
                category: .health,
                priority: .high,
                isFlexible: false
            )

            let result = ScheduleConflictEngine.reconcileSchedule(
                tasks: [flexTask, otherMatchTask, fixedTask],
                matches: [muMatch],
                settings: settings,
                calendar: cal,
                now: makeDate("2026-12-28T01:00:00Z")
            )

            let watchBlock = result.watchBlocks[0]
            let movedFlex = result.tasks.first(where: { $0.id == flexTask.id })!
            let movedOtherMatch = result.tasks.first(where: { $0.id == otherMatchTask.id })!
            let keptFixed = result.tasks.first(where: { $0.id == fixedTask.id })!

            expect(!ScheduleConflictEngine.intervalsOverlap(movedFlex.timeInterval, watchBlock.timeInterval), "Flexible task shifted out of MU watch block")
            expect(movedFlex.autoMovedReason != nil, "Flexible task carries Vietnamese autoMovedReason")
            expect(!ScheduleConflictEngine.intervalsOverlap(movedOtherMatch.timeInterval, watchBlock.timeInterval), "Other match task shifted out of MU watch block")
            expect(!ScheduleConflictEngine.intervalsOverlap(movedFlex.timeInterval, movedOtherMatch.timeInterval), "Shifted tasks do not overlap each other")
            expect(keptFixed.startDate == fixedTask.startDate, "Fixed task keeps original time")
            expect(result.unresolvedConflicts.count == 1 && result.unresolvedConflicts[0].taskId == fixedTask.id, "Fixed task produces unresolved conflict with suggested free slot")
            expect(result.shiftedTasks.count == 2, "Reports exactly 2 shifted tasks")
        }

        print("=== 4. Testing Real-Time Live Score Alert Detection ===")
        do {
            let settings = ScheduleSettings()
            let prev = FootballMatch(
                id: "live1", competitionSlug: "eng.1", competitionName: "Premier League",
                kickoffDate: Date(), homeTeam: manUtd, awayTeam: forest,
                homeScore: 1, awayScore: 1, status: .live, clockDisplay: "65'"
            )
            var scored = prev
            scored.homeScore = 2
            scored.clockDisplay = "68'"
            scored.events = [
                MatchEventItem(id: "g1", minute: "68'", kind: .goal, playerName: "Bruno Fernandes", teamName: "Manchester United", isManUtd: true, detailText: "Bruno Fernandes")
            ]
            let alerts1 = ScheduleConflictEngine.detectLiveAlerts(previous: [prev], updated: [scored], settings: settings)
            expect(alerts1.count == 1, "Detects live goal alert")
            if case .goal(_, let summary) = alerts1.first {
                expect(summary.contains("Bruno Fernandes"), "Goal alert includes scorer name: \(summary)")
            } else {
                expect(false, "Expected .goal alert")
            }

            var ended = scored
            ended.status = .finished
            ended.clockDisplay = "FT"
            let alerts2 = ScheduleConflictEngine.detectLiveAlerts(previous: [scored], updated: [ended], settings: settings)
            expect(alerts2.count == 1, "Detects full-time alert")
        }

        print("=== 5. Testing ESPNParser Against Real Live JSON Files ===")
        do {
            let args = CommandLine.arguments
            if args.count >= 4 {
                let fixData = try Data(contentsOf: URL(fileURLWithPath: args[1]))
                let resData = try Data(contentsOf: URL(fileURLWithPath: args[2]))
                let sumData = try Data(contentsOf: URL(fileURLWithPath: args[3]))

                let fixtures = try ESPNParser.parseSchedule(data: fixData)
                let results = try ESPNParser.parseSchedule(data: resData)
                expect(!fixtures.isEmpty, "Parsed \(fixtures.count) real upcoming MU men's fixtures from ESPN")
                expect(!results.isEmpty, "Parsed \(results.count) real played MU men's results from ESPN")

                let comps = Set((fixtures + results).map(\.competitionSlug))
                expect(comps.contains("eng.1"), "Includes Men's Premier League (eng.1)")
                expect(comps.count >= 3, "Includes multiple competitions: \(comps.sorted().joined(separator: ", "))")
                expect(fixtures.count >= 20, "Includes full upcoming fixture list (\(fixtures.count) matches)")
                expect(fixtures.allSatisfy { MatchFilter.isValidManUtdMensMatch($0) }, "All parsed fixtures pass Men's-only filter")

                if let sampleCompleted = results.first {
                    let enriched = try ESPNParser.applySummary(data: sumData, onto: sampleCompleted)
                    expect(enriched.homeScore != nil && enriched.awayScore != nil, "Summary parsed live/final score: \(enriched.scoreDisplay)")
                    expect(!enriched.events.isEmpty, "Summary parsed \(enriched.events.count) match events (goals/cards)")
                    expect(!enriched.stats.isEmpty, "Summary parsed \(enriched.stats.count) match stats (possession/shots)")
                }
            }
        } catch {
            expect(false, "Live JSON parsing threw error: \(error)")
        }

        print("\n=== SUMMARY: \(passed) passed, \(failed) failed ===")
        exit(failed == 0 ? 0 : 1)
    }
}
