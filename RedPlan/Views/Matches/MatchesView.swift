import SwiftUI

/// Trung tâm Lịch thi đấu & Kết quả Manchester United (Đội nam - Tất cả giải đấu, TRỪ giải nữ).
public struct MatchesView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var selectedSegment: Int = 0 // 0 = Sắp đá / Trực tiếp, 1 = Kết quả
    @State private var selectedCompetition: String = "Tất cả"
    @State private var selectedMatch: FootballMatch?

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    private var filteredMatches: [FootballMatch] {
        let base = selectedSegment == 0 ? viewModel.upcomingMatches : viewModel.completedMatches
        if selectedCompetition == "Tất cả" {
            return base
        }
        return base.filter { $0.vietnameseCompetitionName == selectedCompetition }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    // Men's-only confirmation strip
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(RedPlanTheme.redPrimary)
                        Text("Đội Nam Manchester United • Tất cả giải đấu (Đã loại trừ giải nữ)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(RedPlanTheme.card(scheme))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
                    )

                    // Segment Picker
                    Picker("Chế độ xem", selection: $selectedSegment) {
                        Text("Sắp đá (\(viewModel.upcomingMatches.count))").tag(0)
                        Text("Kết quả (\(viewModel.completedMatches.count))").tag(1)
                    }
                    .pickerStyle(.segmented)

                    // Competition Filter Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(viewModel.availableCompetitions, id: \.self) { comp in
                                let isSelected = selectedCompetition == comp
                                Button {
                                    selectedCompetition = comp
                                } label: {
                                    Text(comp)
                                        .font(.system(size: 12, weight: .bold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(isSelected ? RedPlanTheme.redPrimary : RedPlanTheme.card(scheme))
                                                .overlay(
                                                    Capsule().stroke(isSelected ? RedPlanTheme.redPrimary : RedPlanTheme.border(scheme), lineWidth: 1)
                                                )
                                        )
                                        .foregroundColor(isSelected ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if viewModel.isLoadingMatches && viewModel.matches.isEmpty {
                        ProgressView("Đang tải lịch thi đấu Manchester United...")
                            .padding(.vertical, 40)
                    } else if filteredMatches.isEmpty {
                        EmptyStateCard(
                            icon: "sportscourt",
                            title: "Không có trận đấu nào",
                            subtitle: "Kéo xuống để cập nhật lịch thi đấu mới nhất từ máy chủ."
                        )
                    } else {
                        ForEach(filteredMatches) { match in
                            matchRowCard(match: match)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(RedPlanTheme.background(scheme).ignoresSafeArea())
            .refreshable {
                await viewModel.refreshMatchesFromNetwork(force: true)
            }
            .navigationTitle("Trận đấu MU")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await viewModel.refreshMatchesFromNetwork(force: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(RedPlanTheme.redPrimary)
                    }
                }
            }
            .sheet(item: $selectedMatch) { match in
                MatchDetailSheet(viewModel: viewModel, match: match)
            }
        }
    }

    private func matchRowCard(match: FootballMatch) -> some View {
        Button {
            selectedMatch = match
        } label: {
            VStack(spacing: 10) {
                HStack {
                    CompetitionBadge(name: match.vietnameseCompetitionName)
                    Spacer()
                    if match.status.isLiveOrHalftime {
                        LivePulseBadge(text: match.clockDisplay.isEmpty ? "LIVE" : match.clockDisplay)
                    } else if let res = match.manUtdResult {
                        resultPill(res)
                    } else {
                        Text(RedPlanFormatters.dayMonthWeekday(match.kickoffDate))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        TeamCrestView(team: match.homeTeam, size: 32)
                        Text(match.homeTeam.shortName)
                            .font(.system(size: 14, weight: match.homeTeam.isManchesterUnited ? .heavy : .semibold))
                            .foregroundColor(match.homeTeam.isManchesterUnited ? RedPlanTheme.redPrimary : .primary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 2) {
                        if match.status == .scheduled {
                            Text(RedPlanFormatters.timeString(match.kickoffDate))
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundColor(.primary)
                        } else {
                            Text(match.scoreDisplay)
                                .font(.system(size: 19, weight: .black, design: .rounded))
                                .foregroundColor(match.status.isLiveOrHalftime ? RedPlanTheme.redBright : .primary)
                            Text(match.clockDisplay.isEmpty ? match.status.vietnameseLabel : match.clockDisplay)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(minWidth: 66)

                    HStack(spacing: 8) {
                        Text(match.awayTeam.shortName)
                            .font(.system(size: 14, weight: match.awayTeam.isManchesterUnited ? .heavy : .semibold))
                            .foregroundColor(match.awayTeam.isManchesterUnited ? RedPlanTheme.redPrimary : .primary)
                            .lineLimit(1)
                            .multilineTextAlignment(.trailing)
                        TeamCrestView(team: match.awayTeam, size: 32)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }

                HStack(spacing: 8) {
                    if let block = viewModel.watchBlock(for: match.id), match.status != .finished {
                        Label(
                            "Tự chèn lịch xem: \(RedPlanFormatters.timeString(block.watchStart))–\(RedPlanFormatters.timeString(block.watchEnd))",
                            systemImage: "calendar.badge.checkmark"
                        )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(RedPlanTheme.emerald)
                    } else if !match.venueName.isEmpty {
                        Label(match.venueName, systemImage: "mappin.and.ellipse")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(RedPlanFormatters.shortDateString(match.kickoffDate))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(RedPlanTheme.card(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                match.status.isLiveOrHalftime ? RedPlanTheme.redBright.opacity(0.75) : RedPlanTheme.border(scheme),
                                lineWidth: match.status.isLiveOrHalftime ? 1.5 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func resultPill(_ result: ManUtdResult) -> some View {
        let color: Color = {
            switch result {
            case .win: return RedPlanTheme.emerald
            case .draw: return RedPlanTheme.amber
            case .loss: return RedPlanTheme.redPrimary
            }
        }()
        return Text(result.vietnameseTitle.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.16)))
    }
}
