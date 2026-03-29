import Combine
import Foundation

@MainActor
final class TimerUnitListViewModel: ObservableObject {
    @Published private(set) var timerUnits: [TimerUnit] = []
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private let repository: TimerUnitRepository
    private let scheduler: NotificationScheduling
    private let syncService: DeviceSyncing?
    let settings: AppSettings

    init(
        repository: TimerUnitRepository,
        scheduler: NotificationScheduling,
        settings: AppSettings,
        syncService: DeviceSyncing? = nil
    ) {
        self.repository = repository
        self.scheduler = scheduler
        self.settings = settings
        self.syncService = syncService
        reload()
    }

    func reload() {
        timerUnits = repository.fetchAll()
    }

    func toggle(_ timerUnit: TimerUnit) {
        Task {
            do {
                try repository.toggle(id: timerUnit.id, enabled: !timerUnit.enabled)
                reload()
                await scheduler.refreshSchedule()
                await syncService?.pushCurrentState()
            } catch {
                errorMessage = "更新失败"
            }
        }
    }

    func delete(_ timerUnit: TimerUnit) {
        Task {
            do {
                try repository.delete(id: timerUnit.id)
                await scheduler.cancelNotifications(for: timerUnit.id)
                reload()
                await scheduler.refreshSchedule()
                await syncService?.pushCurrentState()
            } catch {
                errorMessage = "删除失败"
            }
        }
    }

    func makeDraftTimerUnit() -> TimerUnit {
        TimerUnit(
            id: UUID(),
            name: "未命名提醒",
            enabled: true,
            startDate: Date(),
            endDate: nil,
            weekdays: Set(1...7),
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 18 * 60,
            intervalMinutes: settings.defaultIntervalMinutes,
            alertStyle: .light,
            title: "提醒一下",
            body: nil,
            autoCleanupEnabled: true,
            autoCleanupDelayMinutes: settings.defaultAutoCleanupDelayMinutes,
            updatedAt: Date()
        )
    }

    func triggerQuickTestReminder() {
        Task {
            let success = await scheduler.triggerQuickTestNotification()
            statusMessage = success ? "测试提醒会在 5 秒后出现" : "测试提醒发送失败，请检查通知权限"
        }
    }
}
