import SwiftUI

/// Màn hình chính Hôm nay:
/// - Thẻ Hero trận Manchester United trực tiếp (real-time) hoặc đếm ngược trận kế tiếp
/// - Tổng quan tiến độ công việc hôm nay & trạng thái chống trùng lịch
/// - Dòng thời gian hợp nhất: Công việc + Khung giờ xem bóng đá MU tự động chèn
public struct TodayView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var showAddSheet = false
    @State private var editingTask: PlanTask?
    @State private var selectedMatch: FootballMatch?

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    private var todayItems: [TimelineItem] {
        viewModel.timelineItems(for: Date())
    }

    private var todayTotalTasks: Int {
        viewModel.taskCount(on: Date())
    }

    private var todayCompletedTasks: Int {
        viewModel.completedTaskCount(on: Date())
    }

    public var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        headerSection

                        if let featured = viewModel.featuredMatch {
                            featuredMatchHero(match: featured)
                        }

                        dailyMetricsRow

                        if !viewModel.recentShifts.isEmpty {
                            autoShiftNoticeBanner
                        }

                        if !viewModel.unresolvedConflicts.isEmpty {
                            unresolvedConflictsBanner
                        }

                        if let err = viewModel.errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "wifi.exclamationmark")
                                    .foregroundColor(RedPlanTheme.amber)
                                Text(err)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(RedPlanTheme.card(scheme)))
                        }

                        timelineSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 90)
                }
                .background(RedPlanTheme.background(scheme).ignoresSafeArea())
                .refreshable {
                    await viewModel.refreshMatchesFromNetwork(force: true)
                }

                // Floating Add Task Button
                Button {
                    showAddSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .bold))
                        Text("Thêm việc")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 13)
                    .background(
                        Capsule()
                            .fill(RedPlanTheme.redPrimary)
                            .shadow(color: RedPlanTheme.redPrimary.opacity(0.45), radius: 10, x: 0, y: 5)
                    )
                }
                .padding(.trailing, 18)
                .padding(.bottom, 16)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAddSheet) {
                TaskEditorSheet(viewModel: viewModel, initialDate: Date())
            }
            .sheet(item: $editingTask) { task in
                TaskEditorSheet(viewModel: viewModel, initialDate: task.startDate, editingTask: task)
            }
            .sheet(item: $selectedMatch) { match in
                MatchDetailSheet(viewModel: viewModel, match: match)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 12) {
            Image("BrandLogo")
                .resizable()
                .scaledToFill()
                .frame(width: 42, height: 42)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(RedPlanTheme.redPrimary.opacity(0.6), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("RedPlan")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.primary)
                Text(RedPlanFormatters.fullDateHeader(Date()))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                Task { await viewModel.refreshMatchesFromNetwork(force: true) }
            } label: {
                ZStack {
                    Circle()
                        .fill(RedPlanTheme.card(scheme))
                        .frame(width: 38, height: 38)
                        .overlay(Circle().stroke(RedPlanTheme.border(scheme), lineWidth: 1))
                    if viewModel.isLoadingMatches || viewModel.isPollingLive {
                        ProgressView()
                            .tint(RedPlanTheme.redPrimary)
                            .scaleEffect(0.85)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(RedPlanTheme.redPrimary)
                    }
                }
            }
        }
    }

    // MARK: - Featured MU Match Hero (Live Score or Real-Time Countdown)

    private func featuredMatchHero(match: FootballMatch) -> some View {
        Button {
            selectedMatch = match
        } label: {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                VStack(spacing: 12) {
                    HStack {
                        CompetitionBadge(name: match.vietnameseCompetitionName)
                        Spacer()
                        if match.status.isLiveOrHalftime {
                            LivePulseBadge(text: "TRỰC TIẾP • \(match.clockDisplay.isEmpty ? "LIVE" : match.clockDisplay)")
                        } else if match.status == .scheduled {
                            Label(
                                RedPlanFormatters.countdownString(to: match.kickoffDate, from: context.date),
                                systemImage: "timer"
                            )
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.18)))
                        } else {
                            Text("KẾT QUẢ GẦN NHẤT")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }

                    HStack(spacing: 10) {
                        VStack(spacing: 6) {
                            TeamCrestView(team: match.homeTeam, size: 46)
                            Text(match.homeTeam.shortName)
                                .font(.system(size: 13, weight: match.homeTeam.isManchesterUnited ? .heavy : .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            if match.status == .scheduled {
                                Text(RedPlanFormatters.timeString(match.kickoffDate))
                                    .font(.system(size: 26, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                Text(RedPlanFormatters.dayMonthWeekday(match.kickoffDate))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.82))
                            } else {
                                Text(match.scoreDisplay)
                                    .font(.system(size: 30, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                Text(match.clockDisplay.isEmpty ? match.status.vietnameseLabel : match.clockDisplay)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(RedPlanTheme.gold)
                            }
                        }
                        .frame(minWidth: 96)

                        VStack(spacing: 6) {
                            TeamCrestView(team: match.awayTeam, size: 46)
                            Text(match.awayTeam.shortName)
                                .font(.system(size: 13, weight: match.awayTeam.isManchesterUnited ? .heavy : .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let block = viewModel.watchBlock(for: match.id) {
                        HStack(spacing: 6) {
                            Image(systemName: "calendar.badge.checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(RedPlanTheme.gold)
                            Text("Khung giờ xem tự động: \(RedPlanFormatters.timeString(block.watchStart)) – \(RedPlanFormatters.timeString(block.watchEnd)) (\(RedPlanFormatters.shortDateString(block.watchStart)))")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.92))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.black.opacity(0.28)))
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(RedPlanTheme.heroGradient)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(RedPlanTheme.redBright.opacity(0.5), lineWidth: 1.2)
                        )
                        .shadow(color: RedPlanTheme.redPrimary.opacity(0.28), radius: 14, x: 0, y: 6)
                )
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Daily Summary Metrics

    private var dailyMetricsRow: some View {
        HStack(spacing: 10) {
            metricTile(
                icon: "checkmark.circle.fill",
                color: RedPlanTheme.emerald,
                value: "\(todayCompletedTasks)/\(todayTotalTasks)",
                label: "Việc hôm nay"
            )
            metricTile(
                icon: "soccerball",
                color: RedPlanTheme.redPrimary,
                value: "\(viewModel.upcomingMatches.count)",
                label: "Trận MU sắp tới"
            )
            metricTile(
                icon: viewModel.unresolvedConflicts.isEmpty ? "shield.checkered" : "exclamationmark.triangle.fill",
                color: viewModel.unresolvedConflicts.isEmpty ? RedPlanTheme.sky : RedPlanTheme.amber,
                value: viewModel.unresolvedConflicts.isEmpty ? "An toàn" : "\(viewModel.unresolvedConflicts.count) trùng",
                label: "Tránh trùng lịch"
            )
        }
    }

    private func metricTile(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(RedPlanTheme.border(scheme), lineWidth: 1)
                )
        )
    }

    // MARK: - Auto-Shift & Conflict Banners

    private var autoShiftNoticeBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("RedPlan đã tự sắp xếp lại lịch", systemImage: "sparkles")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(RedPlanTheme.gold)
                Spacer()
                Button {
                    viewModel.dismissShiftBanner()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
            ForEach(viewModel.recentShifts.prefix(3)) { shift in
                Text("• \"\(shift.taskTitle)\" dời từ \(RedPlanFormatters.timeString(shift.previousStart)) → \(RedPlanFormatters.timeString(shift.newStart)) (\(RedPlanFormatters.shortDateString(shift.newStart)))")
                    .font(.system(size: 12))
                    .foregroundColor(.primary.opacity(0.9))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(RedPlanTheme.gold.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(RedPlanTheme.gold.opacity(0.35), lineWidth: 1))
        )
    }

    private var unresolvedConflictsBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Công việc cố định đang trùng giờ MU", systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(RedPlanTheme.amber)
            ForEach(viewModel.unresolvedConflicts) { conflict in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(conflict.taskTitle)
                            .font(.system(size: 13, weight: .semibold))
                        Text("Gợi ý dời sang \(RedPlanFormatters.timeString(conflict.suggestedStart)) – \(RedPlanFormatters.timeString(conflict.suggestedEnd))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("Dời ngay") {
                        viewModel.applySuggestedSlot(for: conflict)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(RedPlanTheme.redPrimary))
                    .foregroundColor(.white)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(RedPlanTheme.amber.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(RedPlanTheme.amber.opacity(0.4), lineWidth: 1))
        )
    }

    // MARK: - Today's Combined Timeline

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Kế hoạch hôm nay")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                Spacer()
                Text("\(todayItems.count) mục")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)

            if todayItems.isEmpty {
                EmptyStateCard(
                    icon: "calendar.badge.plus",
                    title: "Hôm nay đang trống lịch",
                    subtitle: "Nhấn nút \"+ Thêm việc\" để lên kế hoạch. Nếu Manchester United đá hôm nay, RedPlan sẽ tự động chèn giờ xem!"
                )
            } else {
                ForEach(todayItems) { item in
                    switch item {
                    case .matchWatch(let block):
                        MatchWatchTimelineCard(block: block) {
                            selectedMatch = block.match
                        }
                    case .task(let task):
                        TaskTimelineCard(
                            task: task,
                            onToggleComplete: { viewModel.toggleTaskCompletion(task) },
                            onEdit: { editingTask = task },
                            onDelete: { viewModel.deleteTask(task) },
                            onRestoreOriginal: task.originalStartDate != nil ? { viewModel.restoreOriginalTime(for: task) } : nil
                        )
                    }
                }
            }
        }
    }
}
