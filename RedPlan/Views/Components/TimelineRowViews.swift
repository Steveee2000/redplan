import SwiftUI

// MARK: - Auto-Inserted Manchester United Match Watch Card in Timeline

public struct MatchWatchTimelineCard: View {
    @Environment(\.colorScheme) private var scheme
    let block: MatchWatchBlock
    let onTap: () -> Void

    public init(block: MatchWatchBlock, onTap: @escaping () -> Void) {
        self.block = block
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                // Header tag row
                HStack(spacing: 6) {
                    Image(systemName: "soccerball")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                    Text("XEM BÓNG ĐÁ MU • TỰ ĐỘNG XẾP LỊCH")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    if block.match.status.isLiveOrHalftime {
                        LivePulseBadge(text: block.match.clockDisplay.isEmpty ? "LIVE" : block.match.clockDisplay)
                    } else {
                        Text("\(RedPlanFormatters.timeString(block.watchStart)) – \(RedPlanFormatters.timeString(block.watchEnd))")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(RedPlanTheme.gold)
                    }
                }

                // Matchup center row
                HStack(spacing: 10) {
                    HStack(spacing: 7) {
                        TeamCrestView(team: block.match.homeTeam, size: 30)
                        Text(block.match.homeTeam.shortName)
                            .font(.system(size: 14, weight: block.match.homeTeam.isManchesterUnited ? .heavy : .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 2) {
                        if block.match.status == .scheduled {
                            Text(RedPlanFormatters.timeString(block.match.kickoffDate))
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                            Text("Bóng lăn")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.white.opacity(0.72))
                        } else {
                            Text(block.match.scoreDisplay)
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Text(block.match.clockDisplay.isEmpty ? block.match.status.vietnameseLabel : block.match.clockDisplay)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(RedPlanTheme.gold)
                        }
                    }
                    .frame(minWidth: 64)

                    HStack(spacing: 7) {
                        Text(block.match.awayTeam.shortName)
                            .font(.system(size: 14, weight: block.match.awayTeam.isManchesterUnited ? .heavy : .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .multilineTextAlignment(.trailing)
                        TeamCrestView(team: block.match.awayTeam, size: 30)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }

                // Footer metadata
                HStack(spacing: 8) {
                    CompetitionBadge(name: block.match.vietnameseCompetitionName)
                    if !block.match.venueName.isEmpty {
                        Label(block.match.venueName, systemImage: "mappin.and.ellipse")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.65))
                }

                if block.wasAdjustedToAvoidOtherMatch, let note = block.adjustmentNote {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                        Text(note)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(2)
                    }
                    .foregroundColor(RedPlanTheme.gold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.28)))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(RedPlanTheme.heroGradient)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(RedPlanTheme.redBright.opacity(0.55), lineWidth: 1.2)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - User Plan Task Timeline Card

public struct TaskTimelineCard: View {
    @Environment(\.colorScheme) private var scheme
    let task: PlanTask
    let onToggleComplete: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onRestoreOriginal: (() -> Void)?

    public init(
        task: PlanTask,
        onToggleComplete: @escaping () -> Void,
        onEdit: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onRestoreOriginal: (() -> Void)? = nil
    ) {
        self.task = task
        self.onToggleComplete = onToggleComplete
        self.onEdit = onEdit
        self.onDelete = onDelete
        self.onRestoreOriginal = onRestoreOriginal
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Left time column
            VStack(alignment: .trailing, spacing: 2) {
                Text(RedPlanFormatters.timeString(task.startDate))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(task.isCompleted ? .secondary : .primary)
                Text(RedPlanFormatters.timeString(task.endDate))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            .frame(width: 46, alignment: .trailing)

            // Category accent bar
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: task.category.accentHex).opacity(task.isCompleted ? 0.35 : 1.0))
                .frame(width: 4)
                .padding(.vertical, 2)

            // Main content
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 8) {
                    Button(action: onToggleComplete) {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(task.isCompleted ? RedPlanTheme.emerald : Color(hex: task.category.accentHex))
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(task.title)
                            .font(.system(size: 15, weight: .semibold))
                            .strikethrough(task.isCompleted)
                            .foregroundColor(task.isCompleted ? .secondary : .primary)
                            .lineLimit(2)

                        if !task.notes.isEmpty {
                            Text(task.notes)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 4)

                    Menu {
                        Button(action: onEdit) {
                            Label("Chỉnh sửa", systemImage: "pencil")
                        }
                        Button(action: onToggleComplete) {
                            Label(task.isCompleted ? "Đánh dấu chưa xong" : "Hoàn thành", systemImage: "checkmark.circle")
                        }
                        if task.originalStartDate != nil, let onRestoreOriginal {
                            Button(action: onRestoreOriginal) {
                                Label("Khôi phục giờ cũ (Khóa cố định)", systemImage: "arrow.uturn.backward")
                            }
                        }
                        Divider()
                        Button(role: .destructive, action: onDelete) {
                            Label("Xóa công việc", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                    }
                }

                // Metadata pills
                HStack(spacing: 6) {
                    Label(task.category.title, systemImage: task.category.iconName)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color(hex: task.category.accentHex))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: task.category.accentHex).opacity(0.14)))

                    Text(task.priority.title)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(hex: task.priority.accentHex))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: task.priority.accentHex).opacity(0.14)))

                    if task.reminder != .none {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }

                    if !task.isFlexible {
                        Label("Cố định", systemImage: "lock.fill")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }

                // Auto-moved reason pill
                if let reason = task.autoMovedReason {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 10, weight: .bold))
                        Text(reason)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(2)
                    }
                    .foregroundColor(RedPlanTheme.amber)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 8).fill(RedPlanTheme.amber.opacity(0.12)))
                }
            }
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
        .contentShape(Rectangle())
        .onTapGesture(perform: onEdit)
    }
}
