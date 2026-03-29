import Foundation

@MainActor
protocol NotificationScheduling: AnyObject {
    func refreshSchedule() async
    func cancelNotifications(for timerUnitID: UUID) async
    func triggerQuickTestNotification() async -> Bool
}

@MainActor
final class SyncStatusStore: ObservableObject {
    private enum Keys {
        static let message = "sync.status.message"
        static let detail = "sync.status.detail"
        static let isSyncing = "sync.status.isSyncing"
        static let updatedAt = "sync.status.updatedAt"
    }

    @Published private(set) var message: String = "等待同步"
    @Published private(set) var detail: String?
    @Published private(set) var isSyncing = false

    init() {
        let defaults = UserDefaults.standard
        if let storedMessage = defaults.string(forKey: Keys.message) {
            message = storedMessage
        }
        detail = defaults.string(forKey: Keys.detail)
        isSyncing = defaults.bool(forKey: Keys.isSyncing)
    }

    func update(
        message: String,
        detail: String? = nil,
        isSyncing: Bool = false
    ) {
        self.message = message
        self.detail = detail
        self.isSyncing = isSyncing

        let defaults = UserDefaults.standard
        defaults.set(message, forKey: Keys.message)
        defaults.set(detail, forKey: Keys.detail)
        defaults.set(isSyncing, forKey: Keys.isSyncing)
        defaults.set(Date(), forKey: Keys.updatedAt)
    }
}

@MainActor
protocol DeviceSyncing: AnyObject {
    var status: SyncStatusStore { get }
    func activate()
    func pushCurrentState() async
    func refreshFromPeer() async
}

@MainActor
final class NoOpDeviceSyncService: DeviceSyncing {
    let status = SyncStatusStore()

    func activate() {}
    func pushCurrentState() async {}
    func refreshFromPeer() async {}
}
