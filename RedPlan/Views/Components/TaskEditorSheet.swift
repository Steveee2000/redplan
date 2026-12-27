import SwiftUI

/// Form thêm / sửa công việc tích hợp kiểm tra trùng giờ xem Manchester United & gợi ý giờ trống 1 chạm.
public struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: RedPlanViewModel

    private let editingTask: PlanTask?

    @State private var title: String
    @State private var notes: String
    @State private var startDate: Date
    @State private var durationMinutes: Int
    @State private var category: TaskCategory
    @State private var priority: TaskPriority
    @State private var reminder: ReminderOption
    @State private var isFlexible: Bool

    private let quickDurations = [30, 45, 60, 90, 120]

    public init(viewModel: RedPlanViewModel, initialDate: Date = Date(), editingTask: PlanTask? = nil) {
        self.viewModel = viewModel
        self.editingTask = editingTask

        if let task = editingTask {
            _title = State(initialValue: task.title)
            _notes = State(initialValue: task.notes)
            _startDate = State(initialValue: task.startDate)
            _durationMinutes = State(initialValue: task.durationMinutes)
            _category = State(initialValue: task.category)
            _priority = State(initialValue: task.priority)
            _reminder = State(initialValue: task.reminder)
            _isFlexible = State(initialValue: task.isFlexible)
        } else {
            let rounded = Self.defaultStartDate(on: initialDate)
            _title = State(initialValue: "")
            _notes = State(initialValue: "")
            _startDate = State(initialValue: rounded)
            _durationMinutes = State(initialValue: 60)
            _category = State(initialValue: .work)
            _priority = State(initialValue: .medium)
            _reminder = State(initialValue: .min15)
            _isFlexible = State(initialValue: true)
        }
    }

    private var endDate: Date {
        startDate.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }

    private var currentConflicts: [String] {
        viewModel.detectConflicts(start: startDate, end: endDate, excludingTaskId: editingTask?.id)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin kế hoạch") {
                    TextField("Tên công việc hoặc sự kiện...", text: $title)
                        .font(.body.weight(.medium))
                    TextField("Ghi chú (không bắt buộc)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Thời gian thực hiện") {
                    DatePicker("Bắt đầu", selection: $startDate, displayedComponents: [.date, .hourAndMinute])
                        .environment(\.locale, RedPlanFormatters.viLocale)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Thời lượng")
                            Spacer()
                            Text("\(durationMinutes) phút (đến \(RedPlanFormatters.timeString(endDate)))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(RedPlanTheme.redPrimary)
                        }
                        HStack(spacing: 8) {
                            ForEach(quickDurations, id: \.self) { min in
                                Button {
                                    durationMinutes = min
                                } label: {
                                    Text(min >= 60 ? (min % 60 == 0 ? "\(min / 60)g" : "\(min / 60)g\(min % 60)") : "\(min)p")
                                        .font(.system(size: 13, weight: .bold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(durationMinutes == min ? RedPlanTheme.redPrimary : Color.secondary.opacity(0.15))
                                        )
                                        .foregroundColor(durationMinutes == min ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    // Live conflict feedback right inside the editor!
                    if currentConflicts.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(RedPlanTheme.emerald)
                            Text("Khung giờ trống — không đụng lịch đá MU hay việc khác")
                                .font(.footnote.weight(.medium))
                                .foregroundColor(RedPlanTheme.emerald)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(RedPlanTheme.amber)
                                Text("Phát hiện trùng lịch!")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(RedPlanTheme.amber)
                            }
                            ForEach(currentConflicts, id: \.self) { msg in
                                Text("• \(msg)")
                                    .font(.footnote)
                                    .foregroundColor(.secondary)
                            }
                            Button {
                                let suggested = viewModel.suggestFreeSlot(
                                    durationMinutes: durationMinutes,
                                    preferredStart: startDate,
                                    excludingTaskId: editingTask?.id
                                )
                                startDate = suggested.start
                            } label: {
                                Label("Tự chọn khung giờ trống gần nhất", systemImage: "wand.and.stars")
                                    .font(.footnote.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(RedPlanTheme.redPrimary))
                                    .foregroundColor(.white)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Phân loại & Ưu tiên") {
                    Picker("Danh mục", selection: $category) {
                        ForEach(TaskCategory.allCases) { cat in
                            Label(cat.title, systemImage: cat.iconName).tag(cat)
                        }
                    }

                    Picker("Mức ưu tiên", selection: $priority) {
                        ForEach(Array(TaskPriority.allCases.reversed())) { p in
                            Text(p.title).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("Thông báo nhắc", selection: $reminder) {
                        ForEach(ReminderOption.allCases) { opt in
                            Text(opt.title).tag(opt)
                        }
                    }

                    Toggle(isOn: $isFlexible) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Linh hoạt tránh giờ bóng đá MU")
                            Text("Tự động dời sang giờ trống gần nhất nếu lịch MU thay đổi hoặc trùng giờ.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .tint(RedPlanTheme.redPrimary)
                }
            }
            .navigationTitle(editingTask == nil ? "Thêm kế hoạch" : "Sửa kế hoạch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        saveTask()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func saveTask() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        if var existing = editingTask {
            existing.title = trimmedTitle
            existing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.startDate = startDate
            existing.endDate = endDate
            existing.category = category
            existing.priority = priority
            existing.reminder = reminder
            existing.isFlexible = isFlexible
            viewModel.updateTask(existing)
        } else {
            let newTask = PlanTask(
                title: trimmedTitle,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                startDate: startDate,
                endDate: endDate,
                category: category,
                priority: priority,
                isFlexible: isFlexible,
                reminder: reminder
            )
            viewModel.addTask(newTask)
        }
    }

    private static func defaultStartDate(on baseDate: Date) -> Date {
        let cal = Calendar.current
        if cal.isDateInToday(baseDate) {
            let nextHour = Date().addingTimeInterval(30 * 60)
            let secs = (nextHour.timeIntervalSince1970 / 900.0).rounded(.up) * 900.0
            return Date(timeIntervalSince1970: secs)
        } else {
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: baseDate) ?? baseDate
        }
    }
}
