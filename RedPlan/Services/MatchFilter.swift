import Foundation

/// Lọc nghiêm ngặt lịch thi đấu của đội nam Manchester United ở tất cả các giải đấu,
/// loại bỏ hoàn toàn các giải đấu hoặc đội bóng nữ (WSL, Women's FA Cup, UWCL, MU Women, ...).
public enum MatchFilter {
    /// Từ khóa nhận diện giải đấu / đội bóng nữ trong slug (ESPN / TheSportsDB)
    private static let excludedSlugTokens: [String] = [
        ".w.", "eng.w", "uefa.w", "fifa.w", "wchampions", "uwcl",
        "wsl", "fawsl", "nwsl", "women", "female", "ladies", "eng.pl2"
    ]

    /// Regex word-boundary nhận diện giải đấu nữ / đội nữ / đội trẻ (tránh match nhầm như "Premier League 2026-27")
    private static let excludedNameRegex: NSRegularExpression? = {
        let pattern = #"(?i)(?:^|[\s\-\(\[/])(?:women|women's|woman|ladies|female|wsl|fawsl|uwcl|wfc|girls|nữ|u21|u23|u19|u18|u17|under-21|under-18|academy|premier league 2)(?:$|[\s\-\)\]/.,:])|\(w\)"#
        return try? NSRegularExpression(pattern: pattern, options: [])
    }()

    /// Trả về `true` nếu trận đấu thuộc giải nữ hoặc đội nữ/trẻ (PHẢI loại bỏ).
    public static func isExcludedWomensOrYouthMatch(
        leagueSlug: String,
        leagueName: String,
        seasonName: String = "",
        eventName: String = "",
        homeTeamName: String = "",
        awayTeamName: String = ""
    ) -> Bool {
        let slugLower = leagueSlug.lowercased()
        for token in excludedSlugTokens {
            if slugLower.contains(token) {
                return true
            }
        }
        if slugLower.hasSuffix(".w") || slugLower.hasSuffix("-w") {
            return true
        }

        let combined = [leagueName, seasonName, eventName, homeTeamName, awayTeamName]
            .joined(separator: " ")

        if let regex = excludedNameRegex {
            let range = NSRange(combined.startIndex..<combined.endIndex, in: combined)
            if regex.firstMatch(in: combined, options: [], range: range) != nil {
                return true
            }
        }

        return false
    }

    /// Trả về `true` nếu trận đấu hợp lệ cho RedPlan (có đội nam Manchester United & không phải giải nữ).
    public static func isValidManUtdMensMatch(_ match: FootballMatch) -> Bool {
        if isExcludedWomensOrYouthMatch(
            leagueSlug: match.competitionSlug,
            leagueName: match.competitionName,
            seasonName: match.roundName ?? "",
            eventName: match.matchTitle,
            homeTeamName: match.homeTeam.name,
            awayTeamName: match.awayTeam.name
        ) {
            return false
        }
        return match.homeTeam.isManchesterUnited || match.awayTeam.isManchesterUnited
    }

    /// Chuyển tên giải đấu sang tên tiếng Việt gọn đẹp.
    public static func vietnameseCompetitionName(slug: String, fallback: String) -> String {
        let s = slug.lowercased()
        if s == "eng.1" || fallback.lowercased().contains("premier league") {
            return "Ngoại hạng Anh"
        }
        if s == "uefa.champions" || fallback.lowercased().contains("champions league") {
            return "UEFA Champions League"
        }
        if s == "uefa.europa" || fallback.lowercased().contains("europa league") {
            return "UEFA Europa League"
        }
        if s == "uefa.europa.conf" || fallback.lowercased().contains("conference league") {
            return "UEFA Conference League"
        }
        if s == "eng.fa" || fallback.lowercased().contains("fa cup") {
            return "FA Cup"
        }
        if s == "eng.league_cup" || fallback.lowercased().contains("carabao") || fallback.lowercased().contains("efl cup") {
            return "Carabao Cup"
        }
        if s == "eng.charity" || fallback.lowercased().contains("community shield") {
            return "Community Shield"
        }
        if s == "uefa.super_cup" || fallback.lowercased().contains("super cup") {
            return "Siêu cúp Châu Âu"
        }
        if s == "fifa.cwc" || fallback.lowercased().contains("club world cup") {
            return "FIFA Club World Cup"
        }
        if s.contains("friendly") || fallback.lowercased().contains("friendly") {
            return "Giao hữu CLB"
        }
        return fallback.isEmpty ? "Giải đấu khác" : fallback
    }

    /// Độ ưu tiên giải đấu khi cần phân giải xung đột giữa 2 trận sát/trùng giờ.
    public static func competitionPriority(slug: String, name: String) -> Int {
        let s = slug.lowercased()
        let n = name.lowercased()
        if s == "uefa.champions" || n.contains("champions league") { return 100 }
        if s == "eng.1" || n.contains("premier league") { return 95 }
        if s == "uefa.europa" || n.contains("europa league") { return 90 }
        if s == "eng.fa" || n.contains("fa cup") { return 85 }
        if s == "uefa.europa.conf" || n.contains("conference league") { return 80 }
        if s == "eng.league_cup" || n.contains("carabao") || n.contains("efl cup") { return 75 }
        if s == "fifa.cwc" || n.contains("club world cup") { return 70 }
        if s == "uefa.super_cup" || s == "eng.charity" { return 65 }
        if s.contains("friendly") || n.contains("friendly") { return 30 }
        return 50
    }
}
