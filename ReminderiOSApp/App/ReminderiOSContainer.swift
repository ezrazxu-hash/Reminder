import Foundation
import SwiftData
import WatchConnectivity

@MainActor
final class ReminderiOSContainer: ObservableObject {
    let settings: AppSettings
    let modelContainer: ModelContainer
    let repository: TimerUnitRepository
    let scheduler: NotificationScheduling
    lazy var syncService: DeviceSyncing = {
        PhoneSyncService(repository: repository)
    }()
    var syncStatus: SyncStatusStore { syncService.status }

    lazy var timerUnitListViewModel: TimerUnitListViewModel = {
        TimerUnitListViewModel(
            repository: repository,
            scheduler: scheduler,
            settings: settings,
            syncService: syncService
        )
    }()

    init(
        settings: AppSettings,
        modelContainer: ModelContainer,
        repository: TimerUnitRepository,
        scheduler: NotificationScheduling
    ) {
        self.settings = settings
        self.modelContainer = modelContainer
        self.repository = repository
        self.scheduler = scheduler
    }

    static func bootstrap() -> ReminderiOSContainer {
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

        if repository.fetchAll().isEmpty {
            [TimerUnit].sampleData.forEach { sample in
                try? repository.save(sample)
            }
        }

        return ReminderiOSContainer(
            settings: settings,
            modelContainer: modelContainer,
            repository: repository,
            scheduler: NoOpNotificationScheduler()
        )
    }

    func makeTimerUnitEditorViewModel(timerUnit: TimerUnit) -> TimerUnitEditorViewModel {
        TimerUnitEditorViewModel(
            timerUnit: timerUnit,
            repository: repository,
            scheduler: scheduler,
            syncService: syncService
        )
    }

    func activateSync() {
        syncService.activate()
    }

    func pushSnapshotToWatch() async {
        await syncService.pushCurrentState()
    }
}

@MainActor
private final class PhoneSyncService: NSObject, DeviceSyncing, WCSessionDelegate {
    private enum Keys {
        static let snapshotData = "timerUnitSnapshotData"
        static let requestSnapshot = "requestSnapshot"
    }

    private let repository: TimerUnitRepository
    private let session: WCSession?
    private let encoder = JSONEncoder()
    private let sourceDevice = "iphone"
    let status = SyncStatusStore()

    init(repository: TimerUnitRepository) {
        self.repository = repository
        self.session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
    }

    func activate() {
        status.update(message: "正在连接 Watch", detail: "准备建立同步会话", isSyncing: true)
        session?.delegate = self
        session?.activate()
    }

    func pushCurrentState() async {
        guard let session, session.activationState == .activated else {
            status.update(message: "未连接到 Watch", detail: "请先打开手表端 Reminder", isSyncing: false)
            return
        }
        let envelope = TimerUnitSyncEnvelope(
            sourceDevice: sourceDevice,
            snapshotDate: Date(),
            timerUnits: repository.fetchAll()
        )

        guard let data = try? encoder.encode(envelope) else {
            status.update(message: "同步失败", detail: "手机端配置无法编码", isSyncing: false)
            return
        }

        do {
            try session.updateApplicationContext([Keys.snapshotData: data])
        } catch {
            status.update(message: "同步失败", detail: error.localizedDescription, isSyncing: false)
            return
        }

        status.update(
            message: session.isReachable ? "正在同步到 Watch" : "已缓存同步包",
            detail: "共 \(envelope.timerUnits.count) 个定时单元",
            isSyncing: true
        )

        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil) { [weak self] error in
                Task { @MainActor in
                    self?.status.update(message: "同步失败", detail: error.localizedDescription, isSyncing: false)
                }
            }
        }

        status.update(
            message: "已同步到 Watch",
            detail: "共 \(envelope.timerUnits.count) 个定时单元",
            isSyncing: false
        )
    }

    func refreshFromPeer() async {
        await pushCurrentState()
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            if activationState == .activated {
                self.status.update(message: "已连接 Watch", detail: "准备同步最新配置", isSyncing: false)
                await self.pushCurrentState()
            } else {
                self.status.update(message: "同步不可用", detail: error?.localizedDescription ?? "WatchConnectivity 未激活", isSyncing: false)
            }
        }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        guard message[Keys.requestSnapshot] as? Bool == true else { return }

        Task { @MainActor in
            self.status.update(message: "Watch 请求同步", detail: "正在发送最新配置", isSyncing: true)
            await self.pushCurrentState()
        }
    }
}
