import SwiftUI

/// Danh sách toàn bộ đội hình đội 1 nam Manchester United kèm Vua phá lưới / Kiến tạo và hồ sơ chi tiết từng cầu thủ.
public struct SquadView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var selectedPosition: SquadPositionGroup = .all
    @State private var searchText: String = ""
    @State private var selectedPlayer: SquadPlayer?

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    private var filteredPlayers: [SquadPlayer] {
        viewModel.squadPlayers.filter { player in
            let matchesPos = (selectedPosition == .all) || (player.positionGroup == selectedPosition)
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty || player.name.lowercased().contains(q) || player.jersey.lowercased().contains(q) || player.citizenship.lowercased().contains(q)
            return matchesPos && matchesQuery
        }
    }

    private var topScorer: SquadPlayer? {
        viewModel.squadPlayers.max { a, b in
            if a.goals != b.goals { return a.goals < b.goals }
            return a.assists < b.assists
        }
    }

    private var topAssister: SquadPlayer? {
        viewModel.squadPlayers.max { a, b in
            if a.assists != b.assists { return a.assists < b.assists }
            return a.goals < b.goals
        }
    }

    private var mostAppearances: SquadPlayer? {
        viewModel.squadPlayers.max { $0.appearances < $1.appearances }
    }

    public var body: some View {
        VStack(spacing: 14) {
            if viewModel.isLoadingSquad && viewModel.squadPlayers.isEmpty {
                ProgressView("Đang tải đội hình Manchester United...")
                    .padding(.vertical, 40)
            } else if viewModel.squadPlayers.isEmpty {
                EmptyStateCard(
                    icon: "person.3.fill",
                    title: "Chưa tải được đội hình MU",
                    subtitle: "Kéo xuống để tải lại danh sách cầu thủ đội 1 nam Manchester United."
                )
            } else {
                // Top Season Leaders Strip (FotMob style)
                if let scorer = topScorer, let assister = topAssister, let ironman = mostAppearances {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nổi bật mùa giải (Đội Nam MU)")
                            .font(.system(size: 14, weight: .heavy))
                        HStack(spacing: 8) {
                            leaderTile(title: "Vua phá lưới", value: "\(scorer.goals) bàn", player: scorer, accent: RedPlanTheme.redPrimary)
                            leaderTile(title: "Kiến tạo", value: "\(assister.assists) KT", player: assister, accent: RedPlanTheme.gold)
                            leaderTile(title: "Ra sân", value: "\(ironman.appearances) trận", player: ironman, accent: RedPlanTheme.emerald)
                        }
                    }
                }

                // Search bar
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Tìm cầu thủ, số áo hoặc quốc tịch...", text: $searchText)
                        .font(.subheadline)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(RedPlanTheme.card(scheme))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
                )

                // Position filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SquadPositionGroup.allCases) { group in
                            let active = selectedPosition == group
                            Button {
                                selectedPosition = group
                            } label: {
                                Text(group.rawValue)
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(active ? RedPlanTheme.redPrimary : RedPlanTheme.card(scheme))
                                            .overlay(Capsule().stroke(active ? RedPlanTheme.redPrimary : RedPlanTheme.border(scheme), lineWidth: 1))
                                    )
                                    .foregroundColor(active ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Grouped roster sections
                let groupsToShow: [SquadPositionGroup] = selectedPosition == .all
                    ? [.goalkeeper, .defender, .midfielder, .forward]
                    : [selectedPosition]

                ForEach(groupsToShow) { group in
                    let playersInGroup = filteredPlayers.filter { $0.positionGroup == group }
                    if !playersInGroup.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(group.rawValue.uppercased())
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundColor(RedPlanTheme.redPrimary)
                                Spacer()
                                Text("\(playersInGroup.count) cầu thủ")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.top, 4)

                            VStack(spacing: 0) {
                                ForEach(playersInGroup) { player in
                                    squadRow(player)
                                    if player.id != playersInGroup.last?.id {
                                        Divider().opacity(0.25)
                                    }
                                }
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(RedPlanTheme.card(scheme))
                                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
                            )
                        }
                    }
                }
            }
        }
        .sheet(item: $selectedPlayer) { player in
            SquadPlayerDetailSheet(player: player)
                .presentationDetents([.medium, .large])
        }
    }

    private func leaderTile(title: String, value: String, player: SquadPlayer, accent: Color) -> some View {
        Button {
            selectedPlayer = player
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(accent)
                Text(player.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(RedPlanTheme.card(scheme))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }

    private func squadRow(_ player: SquadPlayer) -> some View {
        Button {
            selectedPlayer = player
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(RedPlanTheme.redPrimary.opacity(0.16))
                        .frame(width: 36, height: 36)
                    Text(player.jersey)
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(RedPlanTheme.redPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        if !player.citizenship.isEmpty {
                            Text(player.citizenship)
                        }
                        if let age = player.age {
                            Text("• \(age) tuổi")
                        }
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 8) {
                    if player.goals > 0 {
                        Text("⚽\(player.goals)")
                            .font(.system(size: 12, weight: .bold))
                    }
                    if player.assists > 0 {
                        Text("👟\(player.assists)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(RedPlanTheme.gold)
                    }
                    if player.positionGroup == .goalkeeper && player.saves > 0 {
                        Text("🧤\(player.saves)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(RedPlanTheme.sky)
                    }
                    Text("\(player.appearances)T")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary.opacity(0.7))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Squad Player Season Profile Sheet

public struct SquadPlayerDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let player: SquadPlayer

    public init(player: SquadPlayer) {
        self.player = player
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(RedPlanTheme.redPrimary)
                                .frame(width: 56, height: 56)
                            Text("#\(player.jersey)")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.name)
                                .font(.headline)
                            Text("Manchester United • \(player.positionDetail)")
                                .font(.subheadline)
                                .foregroundColor(RedPlanTheme.redPrimary)
                            HStack(spacing: 8) {
                                if !player.citizenship.isEmpty { Text(player.citizenship) }
                                if let age = player.age { Text("• \(age) tuổi") }
                                if !player.heightDisplay.isEmpty { Text("• \(player.heightDisplay)") }
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Thống kê mùa giải 2026–27") {
                    row("Số trận ra sân", "\(player.appearances)")
                    row("Vào sân từ ghế dự bị", "\(player.subIns)")
                    row("Bàn thắng", "\(player.goals)")
                    row("Kiến tạo", "\(player.assists)")
                    row("Tổng cú sút", "\(player.shots)")
                    row("Sút trúng đích", "\(player.shotsOnTarget)")
                    if player.positionGroup == .goalkeeper || player.saves > 0 {
                        row("Pha cứu thua", "\(player.saves)")
                    }
                    row("Thẻ vàng", "\(player.yellowCards)")
                    row("Thẻ đỏ", "\(player.redCards)")
                    row("Phạm lỗi", "\(player.foulsCommitted)")
                }
            }
            .navigationTitle("Hồ sơ cầu thủ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).font(.body.weight(.bold).monospacedDigit())
        }
    }
}
