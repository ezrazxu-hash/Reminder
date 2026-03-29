import Foundation

@MainActor
protocol NotificationScheduling: AnyObject {
    func refreshSchedule() async
    func cancelNotifications(for timerUnitID: UUID) async
    func triggerQuickTestNotification() async -> Bool
}
