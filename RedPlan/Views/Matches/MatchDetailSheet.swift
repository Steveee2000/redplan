import SwiftUI

/// Trung tâm Chi tiết trận đấu chuẩn FotMob với 5 tab chuyên sâu:
/// 1. Tổng quan (Bàn thắng, Phong độ 5 trận, Khung giờ xem tự động, Diễn biến)
/// 2. Đội hình (Sân cỏ 2D đầy đủ sơ đồ 22 cầu thủ + Dự bị + Chấm điểm)
/// 3. Thống kê (Thanh so sánh kiểm soát bóng, sút, chuyền, phạt góc, thẻ...)
/// 4. Tường thuật (Tường thuật trực tiếp từng phút)
/// 5. Bảng XH (Bảng xếp hạng giải đấu có highlight 2 đội)
public struct MatchDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var match: FootballMatch
    @State private var isRefreshing = false
    @State private var selectedTab: DetailTab = .overview
    @State private var selectedPlayerInfo: SelectedPlayerWrapper?

    private enum DetailTab: String, CaseIterable, Identifiable {
        case overview = "Tổng quan"
        case lineups = "Đội hình"
        case stats = "Thống kê"
        case commentary = "Tường thuật"
        case table = "Bảng XH"

        var id: String { rawValue }
    }

    private struct SelectedPlayerWrapper: Identifiable {
        let id: String
        let player: MatchLineupPlayer
        let teamName: String
    }

    public init(viewModel: RedPlanViewModel, match: FootballMatch) {
        self.viewModel = viewModel
        _match = State(initialValue: match)
    }

    private var liveMatchSnapshot: FootballMatch {
        viewModel.matches.first(where: { $0.id == match.id }) ?? match
    }

    public var body: some View {
        let current = liveMatchSnapshot
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    scoreboardHeader(current)
                    fotMobSubTabBar

                    switch selectedTab {
                    case .overview:
                        overviewContent(current)
                    case .lineups:
                        FootballPitchView(
                            homeLineup: current.homeLineup,
                            awayLineup: current.awayLineup
                        ) { player, teamName in
                            selectedPlayerInfo = SelectedPlayerWrapper(id: player.id, player: player, teamName: teamName)
                        }
                    case .stats:
                        statsTabContent(current)
                    case .commentary:
                        commentaryTabContent(current)
                    case .table:
                        standingsTabContent(current)
                    }
                }
                .padding(16)
            }
            .background(RedPlanTheme.background(scheme).ignoresSafeArea())
            .navigationTitle("Match Center")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        refreshNow()
                    } label: {
                        if isRefreshing {
                            ProgressView().scaleEffect(0.8)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(RedPlanTheme.redPrimary)
                        }
                    }
                }
            }
            .onAppear {
                refreshNow()
                Task {
                    await viewModel.loadStandings(for: current.competitionSlug, force: false)
                }
            }
            .sheet(item: $selectedPlayerInfo) { item in
                MatchPlayerStatsSheet(player: item.player, teamName: item.teamName)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private func refreshNow() {
        isRefreshing = true
        Task {
            let updated = await viewModel.refreshMatchDetail(liveMatchSnapshot)
            match = updated
            isRefreshing = false
        }
    }

    // MARK: - Scoreboard Header

    private func scoreboardHeader(_ current: FootballMatch) -> some View {
        VStack(spacing: 12) {
            HStack {
                CompetitionBadge(name: current.vietnameseCompetitionName)
                Spacer()
                if current.status.isLiveOrHalftime {
                    LivePulseBadge(text: current.clockDisplay.isEmpty ? "TRỰC TIẾP" : "LIVE • \(current.clockDisplay)")
                } else {
                    Text(current.status.vietnameseLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.85))
                }
            }

            HStack(spacing: 12) {
                VStack(spacing: 8) {
                    TeamCrestView(team: current.homeTeam, size: 54)
                    Text(current.homeTeam.shortName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    if current.status == .scheduled {
                        Text(RedPlanFormatters.timeString(current.kickoffDate))
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(RedPlanFormatters.dayMonthWeekday(current.kickoffDate))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                    } else {
                        Text(current.scoreDisplay)
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(current.clockDisplay.isEmpty ? current.status.vietnameseLabel : current.clockDisplay)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(RedPlanTheme.gold)
                    }
                }
                .frame(minWidth: 92)

                VStack(spacing: 8) {
                    TeamCrestView(team: current.awayTeam, size: 54)
                    Text(current.awayTeam.shortName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity)
            }

            // Compact FotMob goal scorers strip right inside scoreboard
            let goals = current.events.filter { $0.kind == .goal || $0.kind == .penalty || $0.kind == .ownGoal }
            if !goals.isEmpty {
                Divider().background(Color.white.opacity(0.2))
                VStack(spacing: 4) {
                    ForEach(goals) { g in
                        HStack(spacing: 6) {
                            Image(systemName: "soccerball")
                                .font(.system(size: 10))
                                .foregroundColor(RedPlanTheme.gold)
                            Text("\(g.playerName) \(g.minute)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.92))
                            Spacer()
                            Text(g.teamName)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.65))
                        }
                    }
                }
            }

            // Venue & Attendance row
            HStack(spacing: 12) {
                if !current.venueName.isEmpty {
                    Label(current.venueCity.isEmpty ? current.venueName : "\(current.venueName), \(current.venueCity)", systemImage: "mappin.and.ellipse")
                }
                if let att = current.attendance, att > 0 {
                    Label("\(att.formatted()) khán giả", systemImage: "person.3.fill")
                }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.white.opacity(0.78))
            .lineLimit(1)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(RedPlanTheme.heroGradient)
        )
    }

    // MARK: - FotMob Horizontal Tab Bar

    private var fotMobSubTabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DetailTab.allCases) { tab in
                    let active = selectedTab == tab
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedTab = tab
                        }
                    } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(active ? RedPlanTheme.redPrimary : RedPlanTheme.card(scheme))
                                    .overlay(
                                        Capsule().stroke(active ? RedPlanTheme.redPrimary : RedPlanTheme.border(scheme), lineWidth: 1)
                                    )
                            )
                            .foregroundColor(active ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Tab 1: Overview (Watch Block + Form Guide + Events)

    @ViewBuilder
    private func overviewContent(_ current: FootballMatch) -> some View {
        if let block = viewModel.watchBlock(for: current.id) {
            watchBlockInfoCard(block)
        }

        if !current.formGuides.isEmpty {
            formGuideCard(current.formGuides)
        }

        if !current.events.isEmpty {
            eventsCard(current)
        } else {
            EmptyStateCard(
                icon: current.status == .scheduled ? "clock.badge.checkmark" : "sparkles",
                title: current.status == .scheduled ? "Trận đấu chưa bắt đầu" : "Chưa có diễn biến chính",
                subtitle: current.status == .scheduled
                    ? "RedPlan sẽ tự động thông báo trước giờ bóng lăn và cập nhật tỷ số, đội hình, thống kê theo thời gian thực."
                    : "Chạm nút làm mới góc trên để cập nhật diễn biến mới nhất."
            )
        }
    }

    private func formGuideCard(_ guides: [TeamFormGuide]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Phong độ 5 trận gần nhất")
                .font(.system(size: 15, weight: .heavy))

            ForEach(guides) { guide in
                VStack(alignment: .leading, spacing: 6) {
                    Text(guide.teamName)
                        .font(.system(size: 13, weight: guide.isManUtd ? .heavy : .semibold))
                        .foregroundColor(guide.isManUtd ? RedPlanTheme.redPrimary : .primary)

                    HStack(spacing: 8) {
                        ForEach(guide.recentMatches) { item in
                            VStack(spacing: 4) {
                                Text(formVietnameseCode(item.resultCode))
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundColor(.white)
                                    .frame(width: 28, height: 22)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(formBadgeColor(item.resultCode)))
                                Text(item.scoreText)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                Text(item.opponentAbbr)
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(RedPlanTheme.elevatedCard(scheme)))
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
    }

    private func watchBlockInfoCard(_ block: MatchWatchBlock) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Khung giờ xem tự động (RedPlan)", systemImage: "calendar.badge.checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(RedPlanTheme.emerald)
                Spacer()
                Text("\(block.durationMinutes)p")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
            }
            Text("\(RedPlanFormatters.timeString(block.watchStart)) – \(RedPlanFormatters.timeString(block.watchEnd)) • ngày \(RedPlanFormatters.shortDateString(block.watchStart))")
                .font(.system(size: 13, weight: .semibold))
            if let note = block.adjustmentNote {
                Text("• \(note)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(RedPlanTheme.amber)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
    }

    private func eventsCard(_ current: FootballMatch) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Diễn biến trận đấu")
                .font(.system(size: 15, weight: .heavy))
            ForEach(current.events) { ev in
                HStack(alignment: .top, spacing: 10) {
                    Text(ev.minute.isEmpty ? "•" : ev.minute)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(RedPlanTheme.redPrimary)
                        .frame(width: 44, alignment: .leading)

                    Image(systemName: ev.kind.iconName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(eventColor(ev.kind))
                        .frame(width: 18)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(ev.playerName)
                            .font(.system(size: 13, weight: ev.isManUtd ? .bold : .semibold))
                            .foregroundColor(ev.isManUtd ? RedPlanTheme.redPrimary : .primary)
                        Text(ev.detailText)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(3)
                    }
                    Spacer()
                }
                if ev.id != current.events.last?.id {
                    Divider().opacity(0.3)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
    }

    // MARK: - Tab 3: Stats

    @ViewBuilder
    private func statsTabContent(_ current: FootballMatch) -> some View {
        if current.stats.isEmpty {
            EmptyStateCard(
                icon: "chart.bar.xaxis",
                title: "Chưa có thống kê trận đấu",
                subtitle: "Thống kê kiểm soát bóng, cú sút, đường chuyền và thẻ phạt sẽ hiển thị ngay khi trận đấu diễn ra."
            )
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(current.homeTeam.shortName)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(current.homeTeam.isManchesterUnited ? RedPlanTheme.redPrimary : .primary)
                    Spacer()
                    Text("So sánh thông số")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(current.awayTeam.shortName)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(current.awayTeam.isManchesterUnited ? RedPlanTheme.redPrimary : .primary)
                }

                ForEach(current.stats) { stat in
                    VStack(spacing: 6) {
                        HStack {
                            Text(stat.homeValue)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                            Spacer()
                            Text(stat.label)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(stat.awayValue)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                        }
                        statBar(homeStr: stat.homeValue, awayStr: stat.awayValue, homeIsMU: current.homeTeam.isManchesterUnited)
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(RedPlanTheme.card(scheme))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
            )
        }
    }

    // MARK: - Tab 4: Live Text Commentary

    @ViewBuilder
    private func commentaryTabContent(_ current: FootballMatch) -> some View {
        if current.commentary.isEmpty {
            EmptyStateCard(
                icon: "text.bubble.fill",
                title: "Chưa có tường thuật từng phút",
                subtitle: "Tường thuật trực tiếp từng tình huống trên sân sẽ cập nhật tự động trong suốt trận đấu."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(current.commentary) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Text(item.minute.isEmpty ? "•" : item.minute)
                            .font(.system(size: 12, weight: .heavy, design: .monospaced))
                            .foregroundColor(item.isHighlight ? RedPlanTheme.gold : RedPlanTheme.redPrimary)
                            .frame(width: 44, alignment: .leading)

                        Text(item.text)
                            .font(.system(size: 13, weight: item.isHighlight ? .bold : .regular))
                            .foregroundColor(.primary)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(item.isHighlight ? RedPlanTheme.redPrimary.opacity(0.14) : RedPlanTheme.card(scheme))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(item.isHighlight ? RedPlanTheme.redPrimary.opacity(0.45) : RedPlanTheme.border(scheme), lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    // MARK: - Tab 5: Live Competition Table

    @ViewBuilder
    private func standingsTabContent(_ current: FootballMatch) -> some View {
        if let table = viewModel.standingsTables[current.competitionSlug], !table.entries.isEmpty {
            StandingsTableContent(
                table: table,
                highlightedTeamIds: [current.homeTeam.id, current.awayTeam.id]
            )
        } else if viewModel.isLoadingStandings {
            ProgressView("Đang tải bảng xếp hạng...")
                .padding(.vertical, 32)
        } else {
            EmptyStateCard(
                icon: "list.number",
                title: "Giải đấu loại trực tiếp / Chưa có BXH",
                subtitle: "Bảng xếp hạng áp dụng cho Ngoại hạng Anh, Champions League, Europa League và Conference League."
            )
        }
    }

    // MARK: - Helpers

    private func statBar(homeStr: String, awayStr: String, homeIsMU: Bool) -> some View {
        let hVal = Double(homeStr.replacingOccurrences(of: "%", with: "")) ?? 0
        let aVal = Double(awayStr.replacingOccurrences(of: "%", with: "")) ?? 0
        let total = max(1, hVal + aVal)
        let ratio = CGFloat(hVal / total)

        return GeometryReader { geo in
            HStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(homeIsMU ? RedPlanTheme.redPrimary : Color.gray.opacity(0.55))
                    .frame(width: max(4, geo.size.width * ratio))
                RoundedRectangle(cornerRadius: 4)
                    .fill(!homeIsMU ? RedPlanTheme.redPrimary : Color.gray.opacity(0.55))
            }
        }
        .frame(height: 6)
    }

    private func formBadgeColor(_ code: String) -> Color {
        switch code {
        case "W": return RedPlanTheme.emerald
        case "L": return RedPlanTheme.redPrimary
        default: return RedPlanTheme.amber
        }
    }

    private func formVietnameseCode(_ code: String) -> String {
        switch code {
        case "W": return "T"
        case "L": return "B"
        default: return "H"
        }
    }

    private func eventColor(_ kind: MatchEventKind) -> Color {
        switch kind {
        case .goal, .penalty: return RedPlanTheme.emerald
        case .ownGoal, .redCard: return RedPlanTheme.redBright
        case .yellowCard: return RedPlanTheme.gold
        case .substitution: return RedPlanTheme.sky
        case .other: return .secondary
        }
    }
}
