import SwiftUI

/// Chi tiết trận đấu Manchester United: tỷ số thời gian thực, phút thi đấu, diễn biến bàn thắng/thẻ phạt, thống kê và khung giờ xem tự động.
public struct MatchDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var match: FootballMatch
    @State private var isRefreshing = false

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
                VStack(spacing: 16) {
                    scoreboardHeader(current)

                    if let block = viewModel.watchBlock(for: current.id) {
                        watchBlockInfoCard(block)
                    }

                    if !current.events.isEmpty {
                        eventsCard(current)
                    }

                    if !current.stats.isEmpty {
                        statsCard(current)
                    }

                    if current.events.isEmpty && current.stats.isEmpty {
                        EmptyStateCard(
                            icon: current.status == .scheduled ? "clock.badge.checkmark" : "chart.bar.xaxis",
                            title: current.status == .scheduled ? "Trận đấu chưa bắt đầu" : "Chưa có thống kê chi tiết",
                            subtitle: current.status == .scheduled
                                ? "RedPlan sẽ tự động thông báo trước giờ bóng lăn và cập nhật tỷ số, cầu thủ ghi bàn theo thời gian thực ngay khi trận đấu diễn ra."
                                : "Nhấn nút làm mới ở góc trên để tải lại dữ liệu trực tiếp."
                        )
                    }
                }
                .padding(16)
            }
            .background(RedPlanTheme.background(scheme).ignoresSafeArea())
            .navigationTitle("Chi tiết trận đấu")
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

    private func scoreboardHeader(_ current: FootballMatch) -> some View {
        VStack(spacing: 14) {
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
                    TeamCrestView(team: current.homeTeam, size: 58)
                    Text(current.homeTeam.name)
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
                .frame(minWidth: 94)

                VStack(spacing: 8) {
                    TeamCrestView(team: current.awayTeam, size: 58)
                    Text(current.awayTeam.name)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity)
            }

            if !current.venueName.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                    Text(current.venueCity.isEmpty ? current.venueName : "\(current.venueName), \(current.venueCity)")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(RedPlanTheme.heroGradient)
        )
    }

    private func watchBlockInfoCard(_ block: MatchWatchBlock) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Lịch xem tự động trong RedPlan", systemImage: "calendar.badge.checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(RedPlanTheme.emerald)
                Spacer()
                Text("\(block.durationMinutes) phút")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
            }
            Text("Khung giờ đã giữ chỗ: \(RedPlanFormatters.timeString(block.watchStart)) – \(RedPlanFormatters.timeString(block.watchEnd)) ngày \(RedPlanFormatters.shortDateString(block.watchStart))")
                .font(.system(size: 13, weight: .medium))
            Text("Hệ thống tự động tránh đụng trận khác và dời các công việc linh hoạt sang khung giờ trống.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            if let note = block.adjustmentNote {
                Text("• \(note)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(RedPlanTheme.amber)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
    }

    private func eventsCard(_ current: FootballMatch) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Diễn biến nổi bật")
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
                    Divider().opacity(0.35)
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

    private func statsCard(_ current: FootballMatch) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(current.homeTeam.shortName)
                    .font(.system(size: 12, weight: .bold))
                Spacer()
                Text("Thống kê trận đấu")
                    .font(.system(size: 15, weight: .heavy))
                Spacer()
                Text(current.awayTeam.shortName)
                    .font(.system(size: 12, weight: .bold))
            }

            ForEach(current.stats) { stat in
                VStack(spacing: 5) {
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

    private func statBar(homeStr: String, awayStr: String, homeIsMU: Bool) -> some View {
        let hVal = Double(homeStr.replacingOccurrences(of: "%", with: "")) ?? 0
        let aVal = Double(awayStr.replacingOccurrences(of: "%", with: "")) ?? 0
        let total = max(1, hVal + aVal)
        let ratio = CGFloat(hVal / total)

        return GeometryReader { geo in
            HStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(homeIsMU ? RedPlanTheme.redPrimary : Color.gray.opacity(0.6))
                    .frame(width: max(4, geo.size.width * ratio))
                RoundedRectangle(cornerRadius: 4)
                    .fill(!homeIsMU ? RedPlanTheme.redPrimary : Color.gray.opacity(0.6))
            }
        }
        .frame(height: 6)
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
