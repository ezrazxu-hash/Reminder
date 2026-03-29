import Combine
import Foundation
import SwiftData

@MainActor
final class AppContainer: ObservableObject {
    let settings: AppSettings
    let modelContainer: ModelContainer
    let repository: TimerUnitRepository
    let historyStore: ReminderHistoryStore
    let scheduler: NotificationScheduling
    lazy var timerUnitListViewModel: TimerUnitListViewModel = {
        TimerUnitListViewModel(
            repository: repository,
            scheduler: scheduler,
            settings: settings
        )
    }()

    init(
        settings: AppSettings,
        modelContainer: ModelContainer,
        repository: TimerUnitRepository,
        historyStore: ReminderHistoryStore,
        scheduler: NotificationScheduling
    ) {
        self.settings = settings
        self.modelContainer = modelContainer
        self.repository = repository
        self.historyStore = historyStore
        self.scheduler = scheduler
    }

    static func bootstrap() -> AppContainer {
        let settings = AppSettings()
        let schema = Schema([
            TimerUnitRecord.self,
            ReminderHistoryRecord.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        let modelContainer = try! ModelContainer(for: schema, configurations: [modelConfiguration])
        let repository = SwiftDataTimerUnitRepository(
            context: modelContainer.mainContext,
            maxCount: settings.maxTimerUnits
        )
        let historyStore = ReminderHistoryStore(context: modelContainer.mainContext)

        if repository.fetchAll().isEmpty {
            [TimerUnit].sampleData.forEach { sample in
                try? repository.save(sample)
            }
        }

        let scheduler = WatchNotificationScheduler(
            repository: repository,
            historyStore: historyStore,
            settings: settings
        )

        return AppContainer(
            settings: settings,
            modelContainer: modelContainer,
            repository: repository,
            historyStore: historyStore,
            scheduler: scheduler
        )
    }

    func refreshSchedule() async {
        await scheduler.refreshSchedule()
    }

    func makeTimerUnitEditorViewModel(timerUnit: TimerUnit) -> TimerUnitEditorViewModel {
        TimerUnitEditorViewModel(
            timerUnit: timerUnit,
            repository: repository,
            scheduler: scheduler
        )
    }
}
