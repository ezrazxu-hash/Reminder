import SwiftUI

struct ReminderPhoneEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var viewModel: TimerUnitEditorViewModel
    let title: String
    var onSaved: ((TimerUnit) -> Void)?

    @State private var hasEndDate = false

    init(
        viewModel: TimerUnitEditorViewModel,
        title: String,
        onSaved: ((TimerUnit) -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.title = title
        self.onSaved = onSaved
        _hasEndDate = State(initialValue: viewModel.draft.endDate != nil)
    }

    private var timeRange: Binding<ClosedRange<Date>> {
        Binding(
            get: {
                startTimeDate...endTimeDate
            },
            set: { newRange in
                viewModel.draft.dailyStartMinute = Calendar.current.component(.hour, from: newRange.lowerBound) * 60 + Calendar.current.component(.minute, from: newRange.lowerBound)
                viewModel.draft.dailyEndMinute = Calendar.current.component(.hour, from: newRange.upperBound) * 60 + Calendar.current.component(.minute, from: newRange.upperBound)
            }
        )
    }

    private var startTimeDate: Date {
        Self.dateForMinutes(viewModel.draft.dailyStartMinute)
    }

    private var endTimeDate: Date {
        Self.dateForMinutes(viewModel.draft.dailyEndMinute)
    }

    var body: some View {
        Form {
            Section("基础") {
                TextField("名称", text: $viewModel.draft.name)
                Toggle("启用", isOn: $viewModel.draft.enabled)
            }

            Section("生效日期") {
                DatePicker("开始日期", selection: $viewModel.draft.startDate, displayedComponents: .date)
                Toggle("设置结束日期", isOn: $hasEndDate)
                if hasEndDate {
                    DatePicker(
                        "结束日期",
                        selection: Binding(
                            get: { viewModel.draft.endDate ?? viewModel.draft.startDate },
                            set: { viewModel.draft.endDate = $0 }
                        ),
                        displayedComponents: .date
                    )
                }
            }

            Section("星期") {
                ForEach(weekdayItems, id: \.value) { item in
                    Toggle(
                        item.label,
                        isOn: Binding(
                            get: { viewModel.draft.weekdays.contains(item.value) },
                            set: { isOn in
                                if isOn {
                                    viewModel.draft.weekdays.insert(item.value)
                                } else {
                                    viewModel.draft.weekdays.remove(item.value)
                                }
                            }
                        )
                    )
                }
            }

            Section("日内策略") {
                DatePicker(
                    "开始时间",
                    selection: Binding(
                        get: { startTimeDate },
                        set: { newValue in
                            viewModel.draft.dailyStartMinute = Self.minutes(from: newValue)
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
                DatePicker(
                    "结束时间",
                    selection: Binding(
                        get: { endTimeDate },
                        set: { newValue in
                            viewModel.draft.dailyEndMinute = Self.minutes(from: newValue)
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
                Stepper(
                    "间隔 \(viewModel.draft.intervalMinutes) 分钟",
                    value: $viewModel.draft.intervalMinutes,
                    in: 5...180,
                    step: 5
                )
            }

            Section("提醒") {
                Picker("样式", selection: $viewModel.draft.alertStyle) {
                    ForEach(AlertStyle.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                TextField("标题", text: $viewModel.draft.title)
                TextField(
                    "正文",
                    text: Binding(
                        get: { viewModel.draft.body ?? "" },
                        set: { viewModel.draft.body = $0.isEmpty ? nil : $0 }
                    ),
                    axis: .vertical
                )
                .lineLimit(2...4)
            }

            Section("清理") {
                Toggle("自动清理", isOn: $viewModel.draft.autoCleanupEnabled)
                if viewModel.draft.autoCleanupEnabled {
                    Stepper(
                        "延迟 \(viewModel.draft.autoCleanupDelayMinutes) 分钟",
                        value: $viewModel.draft.autoCleanupDelayMinutes,
                        in: 1...60
                    )
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("取消") {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(viewModel.isSaving ? "保存中" : "保存") {
                    viewModel.save()
                }
                .disabled(viewModel.isSaving)
            }
        }
        .alert(
            "提示",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            presenting: viewModel.errorMessage
        ) { _ in
            Button("知道了") {
                viewModel.errorMessage = nil
            }
        } message: { message in
            Text(message)
        }
        .onChange(of: viewModel.didSave) { _, didSave in
            guard didSave else { return }
            onSaved?(viewModel.draft)
            dismiss()
        }
        .onChange(of: hasEndDate) { _, enabled in
            if enabled {
                viewModel.draft.endDate = viewModel.draft.endDate ?? viewModel.draft.startDate
            } else {
                viewModel.draft.endDate = nil
            }
        }
    }

    private var weekdayItems: [(value: Int, label: String)] {
        [
            (1, "周日"),
            (2, "周一"),
            (3, "周二"),
            (4, "周三"),
            (5, "周四"),
            (6, "周五"),
            (7, "周六"),
        ]
    }

    private static func dateForMinutes(_ minutes: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .minute, value: minutes, to: today) ?? today
    }

    private static func minutes(from date: Date) -> Int {
        let calendar = Calendar.current
        return calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}
