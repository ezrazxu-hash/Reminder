import Combine
import Foundation
import SwiftData
import WatchConnectivity

@MainActor
final class AppContainer: ObservableObject {
    let settings: AppSettings
    let modelContainer: ModelContainer
    let repository: TimerUnitRepository
    let historyStore: ReminderHistoryStore
    let scheduler: NotificationScheduling
    lazy var syncService: DeviceSyncing = {
        WatchSyncService(
            repository: repository,
            scheduler: scheduler,
            settings: settings,
            onRemoteStateApplied: { [weak self] in
                self?.timerUnitListViewModel.reload()
            }
        )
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

    func activateSync() {
        syncService.activate()
    }

    func refreshFromPhone() async {
        await syncService.refreshFromPeer()
    }

    func makeTimerUnitEditorViewModel(timerUnit: TimerUnit) -> TimerUnitEditorViewModel {
        TimerUnitEditorViewModel(
            timerUnit: timerUnit,
            repository: repository,
            scheduler: scheduler,
            syncService: syncService
        )
    }
}

@MainActor
private final class WatchSyncService: NSObject, DeviceSyncing, WCSessionDelegate {
    private enum Keys {
        static let snapshotData = "timerUnitSnapshotData"
        static let requestSnapshot = "requestSnapshot"
    }

    private let repository: TimerUnitRepository
    private let scheduler: NotificationScheduling
    private let settings: AppSettings
    private let onRemoteStateApplied: @MainActor () -> Void
    private let session: WCSession?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private var lastSnapshotDate: Date?
    let status = SyncStatusStore()

    init(
        repository: TimerUnitRepository,
        scheduler: NotificationScheduling,
        settings: AppSettings,
        onRemoteStateApplied: @escaping @MainActor () -> Void
    ) {
        self.repository = repository
        self.scheduler = scheduler
        self.settings = settings
        self.onRemoteStateApplied = onRemoteStateApplied
        self.session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
    }

    func activate() {
        status.update(message: "正在连接 iPhone", detail: "准备建立同步会话", isSyncing: true)
        session?.delegate = self
        session?.activate()
    }

    func pushCurrentState() async {
        // The current MVP treats iPhone as the primary source of truth.
        status.update(message: "等待 iPhone 同步", detail: "当前以 iPhone 配置为准", isSyncing: false)
    }

    func refreshFromPeer() async {
        guard let session, session.activationState == .activated else {
            status.update(message: "未连接到 iPhone", detail: "请先打开手机端 Reminder", isSyncing: false)
            return
        }

        status.update(message: "正在请求最新配置", detail: "已向 iPhone 发起同步请求", isSyncing: true)
        session.sendMessage([Keys.requestSnapshot: true], replyHandler: nil, errorHandler: nil)
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            if activationState == .activated {
                self.status.update(message: "已连接 iPhone", detail: "等待同步数据", isSyncing: false)
                await self.refreshFromPeer()
            } else {
                self.status.update(message: "同步不可用", detail: error?.localizedDescription ?? "WatchConnectivity 未激活", isSyncing: false)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        guard let data = applicationContext[Keys.snapshotData] as? Data else { return }

        Task { @MainActor in
            await self.applySnapshotData(data)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        Task { @MainActor in
            await self.applySnapshotData(messageData)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        guard message[Keys.requestSnapshot] as? Bool == true else { return }
    }

    private func applySnapshotData(_ data: Data) async {
        guard let envelope = try? decoder.decode(TimerUnitSyncEnvelope.self, from: data) else {
            status.update(message: "同步失败", detail: "收到的配置数据无法解析", isSyncing: false)
            return
        }
        guard lastSnapshotDate == nil || envelope.snapshotDate >= lastSnapshotDate! else {
            status.update(message: "已忽略旧配置", detail: "手机端有更新的快照", isSyncing: false)
            return
        }

        let incoming = Array(
            envelope.timerUnits
                .sorted(by: { $0.updatedAt > $1.updatedAt })
                .prefix(settings.maxTimerUnits)
        )

        do {
            try repository.replaceAll(with: incoming)
            lastSnapshotDate = envelope.snapshotDate
            onRemoteStateApplied()
            await scheduler.refreshSchedule()
            status.update(
                message: "已从 iPhone 同步",
                detail: "同步了 \(incoming.count) 个定时单元",
                isSyncing: false
            )
        } catch {
            status.update(message: "同步失败", detail: "落库或重排提醒时出错", isSyncing: false)
        }
    }
}
