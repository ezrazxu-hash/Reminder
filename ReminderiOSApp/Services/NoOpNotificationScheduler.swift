import Foundation

@MainActor
final class NoOpNotificationScheduler: NotificationScheduling {
    func refreshSchedule() async {
    }

    func cancelNotifications(for timerUnitID: UUID) async {
    }

    func triggerQuickTestNotification() async -> Bool {
        false
    }
}
