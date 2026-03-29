import SwiftUI

struct TimerUnitEditorView: View {
    @ObservedObject var viewModel: TimerUnitEditorViewModel
    var onSaved: ((TimerUnit) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var hasEndDate: Bool

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    init(
        viewModel: TimerUnitEditorViewModel,
        onSaved: ((TimerUnit) -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.onSaved = onSaved
        _hasEndDate = State(initialValue: viewModel.draft.endDate != nil)
    }

    var body: some View {
        Form {
            Section("基础") {
                TextFieldLink(
                    prompt: Text(viewModel.draft.name.isEmpty ? "未命名提醒" : viewModel.draft.name),
                    label: {
                        LabeledContent("名称", value: viewModel.draft.name)
                    },
                    onSubmit: { text in
                        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            viewModel.draft.name = trimmed
                        }
                    }
                )
                Toggle("启用", isOn: $viewModel.draft.enabled)
            }

            Section("日期") {
                DatePicker("开始日期", selection: $viewModel.draft.startDate, displayedComponents: .date)
                Toggle("结束日期", isOn: $hasEndDate)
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
                WeekdaySelectionView(selection: $viewModel.draft.weekdays)
            }

            Section("时间") {
                NavigationLink {
                    MinutePickerView(title: "开始时间", selection: $viewModel.draft.dailyStartMinute)
                } label: {
                    LabeledContent("开始", value: TimerUnit.format(minutes: viewModel.draft.dailyStartMinute))
                }

                NavigationLink {
                    MinutePickerView(title: "结束时间", selection: $viewModel.draft.dailyEndMinute)
                } label: {
                    LabeledContent("结束", value: TimerUnit.format(minutes: viewModel.draft.dailyEndMinute))
                }

                NavigationLink {
                    IntervalPickerView(selection: $viewModel.draft.intervalMinutes)
                } label: {
                    LabeledContent("间隔", value: "\(viewModel.draft.intervalMinutes) 分钟")
                }
            }

            Section("提醒") {
                NavigationLink {
                    AlertStylePickerView(selection: $viewModel.draft.alertStyle)
                } label: {
                    LabeledContent("样式", value: viewModel.draft.alertStyle.displayName)
                }

                TextFieldLink(
                    prompt: Text(viewModel.draft.title.isEmpty ? "提醒一下" : viewModel.draft.title),
                    label: {
                        LabeledContent("标题", value: viewModel.draft.title)
                    },
                    onSubmit: { text in
                        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        viewModel.draft.title = trimmed.isEmpty ? "提醒一下" : trimmed
                    }
                )

                TextFieldLink(
                    prompt: Text(viewModel.draft.body?.isEmpty == false ? viewModel.draft.body! : "选填"),
                    label: {
                        LabeledContent("正文", value: viewModel.draft.body ?? "选填")
                    },
                    onSubmit: { text in
                        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        viewModel.draft.body = trimmed.isEmpty ? nil : trimmed
                    }
                )
            }

            Section("清理") {
                Toggle("自动清理", isOn: $viewModel.draft.autoCleanupEnabled)
                if viewModel.draft.autoCleanupEnabled {
                    NavigationLink {
                        CleanupDelayPickerView(selection: $viewModel.draft.autoCleanupDelayMinutes)
                    } label: {
                        LabeledContent("延迟", value: "\(viewModel.draft.autoCleanupDelayMinutes) 分钟")
                    }
                }
            }

            Section {
                Text("最多可创建 12 个定时单元")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button(viewModel.isSaving ? "保存中..." : "保存") {
                    viewModel.save()
                }
                .disabled(viewModel.isSaving)
            }
        }
        .navigationTitle("编辑")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(viewModel.isSaving ? "保存中" : "保存") {
                    viewModel.save()
                }
                .disabled(viewModel.isSaving)
            }
        }
        .onChange(of: viewModel.didSave) { _, didSave in
            if didSave {
                onSaved?(viewModel.draft)
                dismiss()
            }
        }
        .onChange(of: hasEndDate) { _, enabled in
            if !enabled {
                viewModel.draft.endDate = nil
            } else if viewModel.draft.endDate == nil {
                viewModel.draft.endDate = viewModel.draft.startDate
            }
        }
        .alert("提示", isPresented: errorPresented, presenting: viewModel.errorMessage) { _ in
            Button("知道了") {
                viewModel.errorMessage = nil
            }
        } message: { message in
            Text(message)
        }
    }
}

private struct MinutePickerView: View {
    let title: String
    @Binding var selection: Int

    private var nearbyValues: [Int] {
        [-2, -1, 0, 1, 2].map { offset in
            normalizedMinute(selection + offset * 5)
        }
    }

    var body: some View {
        List {
            Section {
                Button("更早 5 分钟") {
                    selection = normalizedMinute(selection - 5)
                }
            }

            Section {
                ForEach(nearbyValues, id: \.self) { minute in
                    Button {
                        selection = minute
                    } label: {
                        HStack {
                            Spacer()
                            Text(TimerUnit.format(minutes: minute))
                                .font(minute == selection ? .headline : .body)
                                .foregroundStyle(minute == selection ? .primary : .secondary)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("当前 \(TimerUnit.format(minutes: selection))")
            }

            Section {
                Button("更晚 5 分钟") {
                    selection = normalizedMinute(selection + 5)
                }
            }
        }
        .navigationTitle(title)
    }

    private func normalizedMinute(_ minute: Int) -> Int {
        let minutesPerDay = 24 * 60
        return ((minute % minutesPerDay) + minutesPerDay) % minutesPerDay
    }
}

private struct IntervalPickerView: View {
    @Binding var selection: Int

    private let values = stride(from: 5, through: 180, by: 5).map { $0 }
    private var currentIndex: Int {
        values.firstIndex(of: selection) ?? 0
    }
    private var nearbyValues: [Int] {
        let lower = max(0, currentIndex - 2)
        let upper = min(values.count - 1, currentIndex + 2)
        return Array(values[lower...upper])
    }

    var body: some View {
        List {
            Section {
                Button("更短 5 分钟") {
                    selection = values[max(0, currentIndex - 1)]
                }
                .disabled(currentIndex == 0)
            }

            Section {
                ForEach(nearbyValues, id: \.self) { minute in
                    Button {
                        selection = minute
                    } label: {
                        HStack {
                            Spacer()
                            Text("\(minute) 分钟")
                                .font(minute == selection ? .headline : .body)
                                .foregroundStyle(minute == selection ? .primary : .secondary)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("当前每 \(selection) 分钟")
            }

            Section {
                Button("更长 5 分钟") {
                    selection = values[min(values.count - 1, currentIndex + 1)]
                }
                .disabled(currentIndex == values.count - 1)
            }
        }
        .navigationTitle("间隔")
    }
}

private struct CleanupDelayPickerView: View {
    @Binding var selection: Int

    private let values = Array(1...60)
    private var currentIndex: Int {
        values.firstIndex(of: selection) ?? 0
    }
    private var nearbyValues: [Int] {
        let lower = max(0, currentIndex - 2)
        let upper = min(values.count - 1, currentIndex + 2)
        return Array(values[lower...upper])
    }

    var body: some View {
        List {
            Section {
                Button("更快清理 1 分钟") {
                    selection = values[max(0, currentIndex - 1)]
                }
                .disabled(currentIndex == 0)
            }

            Section {
                ForEach(nearbyValues, id: \.self) { minute in
                    Button {
                        selection = minute
                    } label: {
                        HStack {
                            Spacer()
                            Text("\(minute) 分钟")
                                .font(minute == selection ? .headline : .body)
                                .foregroundStyle(minute == selection ? .primary : .secondary)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("当前 \(selection) 分钟后")
            }

            Section {
                Button("更晚清理 1 分钟") {
                    selection = values[min(values.count - 1, currentIndex + 1)]
                }
                .disabled(currentIndex == values.count - 1)
            }
        }
        .navigationTitle("清理延迟")
    }
}

private struct AlertStylePickerView: View {
    @Binding var selection: AlertStyle

    var body: some View {
        List {
            ForEach(AlertStyle.allCases) { style in
                Button {
                    selection = style
                } label: {
                    HStack {
                        Text(style.displayName)
                        Spacer()
                        if style == selection {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("提醒样式")
    }
}

private struct WeekdaySelectionView: View {
    @Binding var selection: Set<Int>

    private let labels: [(Int, String)] = [
        (2, "一"),
        (3, "二"),
        (4, "三"),
        (5, "四"),
        (6, "五"),
        (7, "六"),
        (1, "日"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(labels, id: \.0) { value, label in
                Toggle(
                    label,
                    isOn: Binding(
                        get: { selection.contains(value) },
                        set: { isSelected in
                            if isSelected {
                                selection.insert(value)
                            } else {
                                selection.remove(value)
                            }
                        }
                    )
                )
            }
        }
    }
}
