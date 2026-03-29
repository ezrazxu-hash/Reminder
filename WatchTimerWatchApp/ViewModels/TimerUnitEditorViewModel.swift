import Combine
import Foundation

@MainActor
final class TimerUnitEditorViewModel: ObservableObject {
    @Published var draft: TimerUnit
    @Published var errorMessage: String?
    @Published private(set) var didSave = false
    @Published private(set) var isSaving = false

    private let repository: TimerUnitRepository
    private let scheduler: NotificationScheduling
    private let syncService: DeviceSyncing?

    init(
        timerUnit: TimerUnit,
        repository: TimerUnitRepository,
        scheduler: NotificationScheduling,
        syncService: DeviceSyncing? = nil
    ) {
        self.draft = timerUnit
        self.repository = repository
        self.scheduler = scheduler
        self.syncService = syncService
    }

    func save() {
        guard !isSaving else { return }
        guard draft.isValid else {
            errorMessage = "请检查名称、星期、时间段和间隔"
            return
        }

        didSave = false
        isSaving = true
        draft.updatedAt = Date()

        Task {
            do {
                try repository.save(draft)
                didSave = true
                isSaving = false

                Task {
                    await scheduler.refreshSchedule()
                    await syncService?.pushCurrentState()
                }
            } catch TimerUnitRepositoryError.limitReached {
                isSaving = false
                errorMessage = "已达到定时单元上限"
            } catch {
                isSaving = false
                errorMessage = "保存失败"
            }
        }
    }
}
