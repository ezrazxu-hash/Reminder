import SwiftUI

struct TimerUnitListView: View {
    @ObservedObject var viewModel: TimerUnitListViewModel
    let makeEditorViewModel: (TimerUnit) -> TimerUnitEditorViewModel
    let makeDetailEditorViewModel: (TimerUnit) -> TimerUnitEditorViewModel
    @ObservedObject var historyStore: ReminderHistoryStore
    @ObservedObject var syncStatus: SyncStatusStore

    @State private var isPresentingEditor = false
    @State private var draft = TimerUnit(
        id: UUID(),
        name: "未命名提醒",
        enabled: true,
        startDate: Date(),
        endDate: nil,
        weekdays: Set(1...7),
        dailyStartMinute: 9 * 60,
        dailyEndMinute: 18 * 60,
        intervalMinutes: 60,
        alertStyle: .light,
        title: "提醒一下",
        body: nil,
        autoCleanupEnabled: true,
        autoCleanupDelayMinutes: 10,
        updatedAt: Date()
    )

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    private var statusPresented: Binding<Bool> {
        Binding(
            get: { viewModel.statusMessage != nil },
            set: { if !$0 { viewModel.statusMessage = nil } }
        )
    }

    var body: some View {
        List {
            Section("同步状态") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: syncStatus.isSyncing ? "arrow.triangle.2.circlepath" : "iphone.and.arrow.forward")
                            .foregroundStyle(syncStatus.isSyncing ? .orange : .green)
                        Text(syncStatus.message)
                    }

                    if let detail = syncStatus.detail {
                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("定时单元") {
                ForEach(viewModel.timerUnits) { timerUnit in
                    NavigationLink {
                        TimerUnitDetailView(
                            timerUnit: timerUnit,
                            makeEditorViewModel: makeDetailEditorViewModel,
                            onUpdated: { _ in
                                viewModel.reload()
                            }
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(timerUnit.name)
                            Text(timerUnit.summary)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button(timerUnit.enabled ? "停用" : "启用") {
                            viewModel.toggle(timerUnit)
                        }
                        .tint(timerUnit.enabled ? .orange : .green)

                        Button("删除", role: .destructive) {
                            viewModel.delete(timerUnit)
                        }
                    }
                }
            }

            NavigationLink {
                ReminderHistoryView(store: historyStore)
            } label: {
                Text("最近提醒")
            }

            Section("调试") {
                Button("快速测试提醒") {
                    viewModel.triggerQuickTestReminder()
                }
            }

            Section {
                Text("最多可创建 \(viewModel.settings.maxTimerUnits) 个定时单元")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Reminder")
        .onAppear {
            viewModel.reload()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    draft = viewModel.makeDraftTimerUnit()
                    isPresentingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            NavigationStack {
                TimerUnitEditorView(
                    viewModel: makeEditorViewModel(draft),
                    onSaved: { _ in
                        viewModel.reload()
                    }
                )
            }
        }
        .onChange(of: isPresentingEditor) { _, isPresented in
            if !isPresented {
                viewModel.reload()
            }
        }
        .alert("提示", isPresented: errorPresented, presenting: viewModel.errorMessage) { _ in
            Button("知道了") {
                viewModel.errorMessage = nil
            }
        } message: { message in
            Text(message)
        }
        .alert("测试提醒", isPresented: statusPresented, presenting: viewModel.statusMessage) { _ in
            Button("知道了") {
                viewModel.statusMessage = nil
            }
        } message: { message in
            Text(message)
        }
    }
}
