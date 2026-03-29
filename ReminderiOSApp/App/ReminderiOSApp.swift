import SwiftUI

@main
struct ReminderiOSApp: App {
    @StateObject private var container = ReminderiOSContainer.bootstrap()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ReminderPhoneListView(
                    viewModel: container.timerUnitListViewModel,
                    syncStatus: container.syncStatus,
                    makeEditorViewModel: { timerUnit in
                        container.makeTimerUnitEditorViewModel(timerUnit: timerUnit)
                    }
                )
            }
            .task {
                container.activateSync()
                await container.pushSnapshotToWatch()
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active else { return }

                Task {
                    container.activateSync()
                    await container.pushSnapshotToWatch()
                }
            }
        }
    }
}
