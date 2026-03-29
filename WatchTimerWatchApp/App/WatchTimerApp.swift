import SwiftUI

@main
struct WatchTimerApp: App {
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
                    historyStore: container.historyStore
                )
            }
            .task {
                await container.refreshSchedule()
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active else { return }

                Task {
                    await container.refreshSchedule()
                }
            }
        }
    }
}
