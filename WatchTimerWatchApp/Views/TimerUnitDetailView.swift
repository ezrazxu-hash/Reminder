import SwiftUI

struct TimerUnitDetailView: View {
    let makeEditorViewModel: (TimerUnit) -> TimerUnitEditorViewModel
    let onUpdated: (TimerUnit) -> Void

    @State private var timerUnit: TimerUnit
    @State private var isPresentingEditor = false

    init(
        timerUnit: TimerUnit,
        makeEditorViewModel: @escaping (TimerUnit) -> TimerUnitEditorViewModel,
        onUpdated: @escaping (TimerUnit) -> Void = { _ in }
    ) {
        self.makeEditorViewModel = makeEditorViewModel
        self.onUpdated = onUpdated
        _timerUnit = State(initialValue: timerUnit)
    }

    var body: some View {
        List {
            Section("概要") {
                LabeledContent("名称", value: timerUnit.name)
                LabeledContent("状态", value: timerUnit.enabled ? "启用中" : "已停用")
                LabeledContent("规则", value: timerUnit.summary)
            }

            Section("提醒") {
                LabeledContent("样式", value: timerUnit.alertStyle.displayName)
                LabeledContent("标题", value: timerUnit.title)
                if let body = timerUnit.body, !body.isEmpty {
                    LabeledContent("正文", value: body)
                }
            }

            Section("清理") {
                LabeledContent("自动清理", value: timerUnit.autoCleanupEnabled ? "开启" : "关闭")
                if timerUnit.autoCleanupEnabled {
                    LabeledContent("延迟", value: "\(timerUnit.autoCleanupDelayMinutes) 分钟")
                }
            }
        }
        .navigationTitle(timerUnit.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("编辑") {
                    isPresentingEditor = true
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            NavigationStack {
                TimerUnitEditorView(
                    viewModel: makeEditorViewModel(timerUnit),
                    onSaved: { updated in
                        timerUnit = updated
                        onUpdated(updated)
                    }
                )
            }
        }
    }
}
