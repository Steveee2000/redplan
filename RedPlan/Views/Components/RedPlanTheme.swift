import SwiftUI

// MARK: - RedPlan Color Palette (Old Trafford Crimson & Obsidian)

public enum RedPlanTheme {
    public static let redPrimary = Color(hex: "#DA291C")
    public static let redBright = Color(hex: "#FF3B30")
    public static let redDeep = Color(hex: "#7A0D08")
    public static let gold = Color(hex: "#F5C518")
    public static let emerald = Color(hex: "#22C55E")
    public static let amber = Color(hex: "#F59E0B")
    public static let sky = Color(hex: "#38BDF8")

    public static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#0A0B0F") : Color(hex: "#F4F5F8")
    }

    public static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#151821") : Color.white
    }

    public static func elevatedCard(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#1C202C") : Color(hex: "#F8F9FB")
    }

    public static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07)
    }

    public static let heroGradient = LinearGradient(
        colors: [Color(hex: "#B91C1C"), Color(hex: "#7F0E0E"), Color(hex: "#18131A")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (218, 41, 28)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

// MARK: - Vietnamese Formatters

public enum RedPlanFormatters {
    public static let viLocale = Locale(identifier: "vi_VN")

    public static func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = viLocale
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    public static func shortDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = viLocale
        f.dateFormat = "dd/MM"
        return f.string(from: date)
    }

    public static func dayMonthWeekday(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = viLocale
        f.dateFormat = "EEE, dd/MM"
        return f.string(from: date).capitalized
    }

    public static func fullDateHeader(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = viLocale
        f.dateFormat = "EEEE, dd 'tháng' MM"
        return f.string(from: date).capitalized
    }

    public static func monthYear(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = viLocale
        f.dateFormat = "'Tháng' MM, yyyy"
        return f.string(from: date)
    }

    public static func countdownString(to target: Date, from now: Date = Date()) -> String {
        let diff = Int(target.timeIntervalSince(now))
        if diff <= 0 { return "Sắp khai cuộc" }
        let days = diff / 86400
        let hours = (diff % 86400) / 3600
        let minutes = (diff % 3600) / 60
        if days > 0 {
            return "Còn \(days) ngày \(hours)g"
        }
        if hours > 0 {
            return "Còn \(hours)g \(minutes)p"
        }
        return "Còn \(max(1, minutes)) phút"
    }
}

// MARK: - Shared UI Badges & Crests

public struct TeamCrestView: View {
    let team: TeamSide
    var size: CGFloat = 38

    public init(team: TeamSide, size: CGFloat = 38) {
        self.team = team
        self.size = size
    }

    public var body: some View {
        Group {
            if let url = team.logoURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    default:
                        fallbackBadge
                    }
                }
            } else {
                fallbackBadge
            }
        }
        .frame(width: size, height: size)
    }

    private var fallbackBadge: some View {
        ZStack {
            Circle()
                .fill(team.isManchesterUnited ? RedPlanTheme.redPrimary : Color.gray.opacity(0.35))
            Text(String(team.abbreviation.prefix(3)))
                .font(.system(size: size * 0.31, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
        }
    }
}

public struct LivePulseBadge: View {
    let text: String
    @State private var pulse = false

    public init(text: String) {
        self.text = text
    }

    public var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Color.white)
                .frame(width: 7, height: 7)
                .scaleEffect(pulse ? 1.25 : 0.7)
                .opacity(pulse ? 1.0 : 0.45)
                .animation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true), value: pulse)
            Text(text)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(RedPlanTheme.redBright))
        .onAppear { pulse = true }
    }
}

public struct CompetitionBadge: View {
    let name: String

    public init(name: String) {
        self.name = name
    }

    public var body: some View {
        Text(name)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(RedPlanTheme.gold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(RedPlanTheme.gold.opacity(0.14))
                    .overlay(Capsule().stroke(RedPlanTheme.gold.opacity(0.32), lineWidth: 0.8))
            )
    }
}

public struct EmptyStateCard: View {
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let title: String
    let subtitle: String

    public init(icon: String, title: String, subtitle: String) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundColor(RedPlanTheme.redPrimary.opacity(0.85))
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(RedPlanTheme.border(scheme), lineWidth: 1)
                )
        )
    }
}
