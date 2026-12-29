import SwiftUI

/// Bảng xếp hạng chuẩn FotMob cho các giải đấu nam (Ngoại hạng Anh, UEFA Champions League, Europa League, Conference League).
/// Tái sử dụng được cả trong Tab BXH & MU lẫn trong Chi tiết trận đấu (highlight 2 đội đang đá).
public struct StandingsTableContent: View {
    @Environment(\.colorScheme) private var scheme
    let table: LeagueStandingsTable
    var highlightedTeamIds: Set<String> = ["360"]

    public init(table: LeagueStandingsTable, highlightedTeamIds: Set<String> = ["360"]) {
        self.table = table
        self.highlightedTeamIds = highlightedTeamIds
    }

    private var distinctZones: [(color: String, label: String)] {
        var seen = Set<String>()
        var zones: [(String, String)] = []
        for entry in table.entries {
            guard let label = entry.vietnameseZoneDescription,
                  let color = entry.zoneColorHex,
                  !seen.contains(label) else { continue }
            seen.insert(label)
            zones.append((color, label))
        }
        return zones
    }

    public var body: some View {
        VStack(spacing: 12) {
            // Table Header + Rows Card
            VStack(spacing: 0) {
                // Column Headers
                HStack(spacing: 6) {
                    Text("#")
                        .frame(width: 24, alignment: .center)
                    Text("Đội bóng")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Tr")
                        .frame(width: 26, alignment: .center)
                    Text("T-H-B")
                        .frame(width: 54, alignment: .center)
                    Text("HS")
                        .frame(width: 32, alignment: .center)
                    Text("Đ")
                        .frame(width: 30, alignment: .trailing)
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(RedPlanTheme.elevatedCard(scheme))

                Divider().opacity(0.3)

                ForEach(table.entries) { entry in
                    standingRow(entry)
                    if entry.id != table.entries.last?.id {
                        Divider().opacity(0.22)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(RedPlanTheme.card(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(RedPlanTheme.border(scheme), lineWidth: 1)
                    )
            )

            // Qualification / Relegation Legend
            if !distinctZones.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Chú thích thứ hạng")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                    ForEach(distinctZones, id: \.label) { zone in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color(hex: zone.color))
                                .frame(width: 10, height: 10)
                            Text(zone.label)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(RedPlanTheme.card(scheme))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
                )
            }
        }
    }

    private func standingRow(_ entry: StandingEntry) -> some View {
        let isMU = entry.isManchesterUnited
        let isHighlighted = highlightedTeamIds.contains(entry.teamId) || isMU

        return HStack(spacing: 6) {
            // Zone color indicator + Rank
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(entry.zoneColorHex.map { Color(hex: $0) } ?? Color.clear)
                    .frame(width: 3, height: 22)
                Text("\(entry.rank)")
                    .font(.system(size: 12, weight: isHighlighted ? .black : .semibold, design: .monospaced))
                    .foregroundColor(isMU ? RedPlanTheme.redPrimary : .primary)
                    .frame(width: 19, alignment: .center)
            }
            .frame(width: 26, alignment: .leading)

            // Crest + Team Name
            HStack(spacing: 7) {
                if let url = entry.logoURL {
                    AsyncImage(url: url) { phase in
                        if case .success(let img) = phase {
                            img.resizable().scaledToFit()
                        } else {
                            Circle().fill(Color.gray.opacity(0.3))
                        }
                    }
                    .frame(width: 20, height: 20)
                }
                Text(entry.shortName)
                    .font(.system(size: 13, weight: isHighlighted ? .heavy : .medium))
                    .foregroundColor(isMU ? RedPlanTheme.redPrimary : .primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(entry.played)")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 26, alignment: .center)

            Text("\(entry.wins)-\(entry.draws)-\(entry.losses)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 54, alignment: .center)

            Text(entry.goalDiffDisplay)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(entry.goalDifference > 0 ? RedPlanTheme.emerald : (entry.goalDifference < 0 ? RedPlanTheme.redBright : .secondary))
                .frame(width: 32, alignment: .center)

            Text("\(entry.points)")
                .font(.system(size: 13, weight: .black, design: .monospaced))
                .foregroundColor(isMU ? RedPlanTheme.redPrimary : .primary)
                .frame(width: 30, alignment: .trailing)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(isMU ? RedPlanTheme.redPrimary.opacity(0.14) : (isHighlighted ? Color.blue.opacity(0.08) : Color.clear))
    }
}
