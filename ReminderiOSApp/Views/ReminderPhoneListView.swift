import SwiftUI

struct ReminderPhoneListView: View {
    @ObservedObject var viewModel: TimerUnitListViewModel
    @ObservedObject var syncStatus: SyncStatusStore
    let makeEditorViewModel: (TimerUnit) -> TimerUnitEditorViewModel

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
    @State private var isPresentingCreate = false

    var body: some View {
        List {
            Section("同步状态") {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: syncStatus.isSyncing ? "applewatch.radiowaves.left.and.right" : "applewatch")
                        .foregroundStyle(syncStatus.isSyncing ? .orange : .green)
                        .font(.title3)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(syncStatus.message)
                            .font(.subheadline)
                        if let detail = syncStatus.detail {
                            Text(detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(viewModel.timerUnits) { timerUnit in
                    NavigationLink {
                        ReminderPhoneEditorView(
                            viewModel: makeEditorViewModel(timerUnit),
                            title: timerUnit.name,
                            onSaved: { _ in
                                viewModel.reload()
                            }
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(timerUnit.name)
                                    .font(.headline)
                                Spacer()
                                Image(systemName: timerUnit.enabled ? "bell.fill" : "bell.slash")
                                    .foregroundStyle(timerUnit.enabled ? .orange : .secondary)
                            }
                            Text(timerUnit.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(timerUnit.enabled ? "停用" : "启用") {
                            viewModel.toggle(timerUnit)
                        }
                        .tint(timerUnit.enabled ? .orange : .green)

                        Button("删除", role: .destructive) {
                            viewModel.delete(timerUnit)
                        }
                    }
                }
            } header: {
                Text("定时单元")
            } footer: {
                Text("iPhone 端优先用于创建和编辑提醒规则，后续可扩展为与 Watch 同步。")
            }
        }
        .navigationTitle("Reminder")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    draft = viewModel.makeDraftTimerUnit()
                    isPresentingCreate = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingCreate) {
            NavigationStack {
                ReminderPhoneEditorView(
                    viewModel: makeEditorViewModel(draft),
                    title: "新建提醒",
                    onSaved: { _ in
                        viewModel.reload()
                    }
                )
            }
        }
        .onAppear {
            viewModel.reload()
        }
    }
}
