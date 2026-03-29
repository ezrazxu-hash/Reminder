import SwiftUI

@main
struct ReminderApp: App {
    @StateObject private var container = AppContainer.bootstrap()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                TimerUnitListView(
                    viewModel: container.timerUnitListViewModel,
                    makeEditorViewModel: { timerUnit in
                        container.makeTimerUnitEditorViewModel(timerUnit: timerUnit)
                    },
                    makeDetailEditorViewModel: { timerUnit in
                        container.makeTimerUnitEditorViewModel(timerUnit: timerUnit)
                    },
                    historyStore: container.historyStore,
                    syncStatus: container.syncStatus
                )
            }
            .task {
                container.activateSync()
                await container.refreshFromPhone()
                await container.refreshSchedule()
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active else { return }

                Task {
                    container.activateSync()
                    await container.refreshFromPhone()
                    await container.refreshSchedule()
                }
            }
        }
    }
}
