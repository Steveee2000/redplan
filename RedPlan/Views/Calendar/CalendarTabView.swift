import SwiftUI

/// Màn hình Lịch tích hợp:
/// - Lịch tháng tiếng Việt (T2 → CN) đánh dấu rõ ngày có trận MU (chấm đỏ / chấm nhấp nháy khi LIVE) và ngày có công việc
/// - Đồng bộ trực tiếp sang ứng dụng Lịch iPhone (Apple Calendar - EventKit)
/// - Xem và thêm kế hoạch nhanh cho bất kỳ ngày nào
public struct CalendarTabView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel
    @ObservedObject private var calendarSync = CalendarSyncManager.shared

    @State private var displayedMonth: Date = Date()
    @State private var showAddSheet = false
    @State private var editingTask: PlanTask?
    @State private var selectedMatch: FootballMatch?
    @State private var isSyncingAppleCal = false

    private let weekdayHeaders = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    private var selectedDayItems: [TimelineItem] {
        viewModel.timelineItems(for: viewModel.selectedDate)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthCalendarCard
                    appleCalendarSyncBar
                    selectedDayTimeline
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(RedPlanTheme.background(scheme).ignoresSafeArea())
            .navigationTitle("Lịch RedPlan")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(RedPlanTheme.redPrimary)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                TaskEditorSheet(viewModel: viewModel, initialDate: viewModel.selectedDate)
            }
            .sheet(item: $editingTask) { task in
                TaskEditorSheet(viewModel: viewModel, initialDate: task.startDate, editingTask: task)
            }
            .sheet(item: $selectedMatch) { match in
                MatchDetailSheet(viewModel: viewModel, match: match)
            }
        }
    }

    // MARK: - Monthly Calendar Card

    private var monthCalendarCard: some View {
        VStack(spacing: 12) {
            // Month navigation header
            HStack {
                Button {
                    shiftMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(RedPlanTheme.elevatedCard(scheme)))
                }

                Spacer()

                VStack(spacing: 2) {
                    Text(RedPlanFormatters.monthYear(displayedMonth))
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                    Button("Về hôm nay") {
                        let today = Date()
                        displayedMonth = today
                        viewModel.selectedDate = today
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(RedPlanTheme.redPrimary)
                }

                Spacer()

                Button {
                    shiftMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(RedPlanTheme.elevatedCard(scheme)))
                }
            }

            // Weekday headers
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(weekdayHeaders, id: \.self) { wd in
                    Text(wd)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(wd == "CN" ? RedPlanTheme.redPrimary : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Days grid
            let days = daysInMonthGrid(for: displayedMonth)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, maybeDate in
                    if let date = maybeDate {
                        dayCell(for: date)
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }

            // Legend
            HStack(spacing: 16) {
                HStack(spacing: 5) {
                    Circle().fill(RedPlanTheme.redPrimary).frame(width: 7, height: 7)
                    Text("Trận MU (Đội nam)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
                HStack(spacing: 5) {
                    Circle().fill(RedPlanTheme.sky).frame(width: 7, height: 7)
                    Text("Công việc")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.top, 2)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(RedPlanTheme.border(scheme), lineWidth: 1)
                )
        )
    }

    private func dayCell(for date: Date) -> some View {
        let cal = Calendar.current
        let isSelected = cal.isDate(date, inSameDayAs: viewModel.selectedDate)
        let isToday = cal.isDateInToday(date)
        let hasMU = viewModel.hasMatch(on: date)
        let hasLive = viewModel.hasLiveMatch(on: date)
        let taskCnt = viewModel.taskCount(on: date)
        let dayNum = cal.component(.day, from: date)

        return Button {
            viewModel.selectedDate = date
        } label: {
            VStack(spacing: 3) {
                Text("\(dayNum)")
                    .font(.system(size: 14, weight: isSelected || isToday ? .heavy : .medium, design: .rounded))
                    .foregroundColor(isSelected ? .white : (isToday ? RedPlanTheme.redPrimary : .primary))

                HStack(spacing: 3) {
                    if hasMU {
                        Circle()
                            .fill(isSelected ? RedPlanTheme.gold : (hasLive ? RedPlanTheme.redBright : RedPlanTheme.redPrimary))
                            .frame(width: hasLive ? 7 : 6, height: hasLive ? 7 : 6)
                    }
                    if taskCnt > 0 {
                        Circle()
                            .fill(isSelected ? Color.white.opacity(0.9) : RedPlanTheme.sky)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? RedPlanTheme.redPrimary : (isToday ? RedPlanTheme.redPrimary.opacity(0.12) : Color.clear))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isToday && !isSelected ? RedPlanTheme.redPrimary.opacity(0.6) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Apple Calendar (EventKit) Sync Bar

    private var appleCalendarSyncBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(RedPlanTheme.redPrimary)

            VStack(alignment: .leading, spacing: 2) {
                Text("Lịch iPhone (Apple Calendar)")
                    .font(.system(size: 13, weight: .bold))
                Text(calendarSync.lastSyncSummary)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Button {
                isSyncingAppleCal = true
                Task {
                    _ = await viewModel.syncNowWithAppleCalendar()
                    isSyncingAppleCal = false
                }
            } label: {
                if isSyncingAppleCal {
                    ProgressView().scaleEffect(0.8)
                } else {
                    Text("Đồng bộ")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(RedPlanTheme.redPrimary))
                }
            }
            .disabled(isSyncingAppleCal)
        }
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

    // MARK: - Selected Day Timeline

    private var selectedDayTimeline: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(RedPlanFormatters.fullDateHeader(viewModel.selectedDate))
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Spacer()
                Button {
                    showAddSheet = true
                } label: {
                    Label("Thêm việc", systemImage: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(RedPlanTheme.redPrimary)
                }
            }

            if selectedDayItems.isEmpty {
                EmptyStateCard(
                    icon: "sun.max.fill",
                    title: "Không có lịch trình ngày này",
                    subtitle: "Chọn ngày có chấm đỏ để xem trận đấu Manchester United hoặc nhấn \"+ Thêm việc\" để lên kế hoạch."
                )
            } else {
                ForEach(selectedDayItems) { item in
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

    // MARK: - Calendar Math (Monday-first grid)

    private func shiftMonth(by delta: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = updated
        }
    }

    private func daysInMonthGrid(for monthDate: Date) -> [Date?] {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Monday
        guard let monthInterval = cal.dateInterval(of: .month, for: monthDate),
              let dayRange = cal.range(of: .day, in: .month, for: monthDate) else {
            return []
        }

        let firstDay = monthInterval.start
        let weekday = cal.component(.weekday, from: firstDay)
        // Convert Sunday=1..Saturday=7 to Monday=0..Sunday=6
        let leadingBlanks = (weekday + 5) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in dayRange {
            if let date = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                cells.append(date)
            }
        }
        return cells
    }
}
