import Foundation
import os
import UserNotifications

@MainActor
final class WatchNotificationScheduler: NSObject, NotificationScheduling, UNUserNotificationCenterDelegate {
    private let logger = Logger(subsystem: "com.example.WatchTimer.watchkitapp", category: "scheduler")
    private let repository: TimerUnitRepository
    private let historyStore: ReminderHistoryStore
    private let settings: AppSettings
    private let calculator = OccurrenceCalculator()
    private let center = UNUserNotificationCenter.current()

    init(
        repository: TimerUnitRepository,
        historyStore: ReminderHistoryStore,
        settings: AppSettings
    ) {
        self.repository = repository
        self.historyStore = historyStore
        self.settings = settings
        super.init()
        center.delegate = self
    }

    func refreshSchedule() async {
        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        let timerUnits = repository.fetchEnabled()
        let window = DateInterval(
            start: Date(),
            end: Date().addingTimeInterval(TimeInterval(settings.scheduleWindowHours * 3600))
        )

        let occurrences = timerUnits.flatMap { calculator.occurrences(for: $0, in: window) }
        let groupedOccurrences = Dictionary(grouping: occurrences, by: \.scheduledTime)
        let scheduledTimes = groupedOccurrences.keys.sorted().prefix(settings.maxPendingNotificationRequests)
        await clearPendingRequests()
        historyStore.removeScheduled(after: Date())

        logger.log("refreshSchedule started with \(timerUnits.count) timer units and \(occurrences.count) occurrences")

        for scheduledTime in scheduledTimes {
            guard let batch = groupedOccurrences[scheduledTime], !batch.isEmpty else { continue }
            let matchedTimerUnits = batch.compactMap { occurrence in
                timerUnits.first(where: { $0.id == occurrence.timerUnitID })
            }
            guard !matchedTimerUnits.isEmpty else { continue }

            let content = UNMutableNotificationContent()
            content.title = mergedTitle(for: matchedTimerUnits)
            content.body = mergedBody(for: matchedTimerUnits)
            content.sound = .default

            switch mergedAlertStyle(for: matchedTimerUnits) {
            case .light:
                content.interruptionLevel = .active
            case .urgent:
                content.interruptionLevel = .timeSensitive
            case .extended:
                content.interruptionLevel = .timeSensitive
            }

            let timeInterval = scheduledTime.timeIntervalSinceNow
            guard timeInterval >= 1 else {
                logger.log("skipping occurrence at \(scheduledTime.formatted(date: .omitted, time: .standard)) because interval was \(timeInterval)")
                continue
            }

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: timeInterval,
                repeats: false
            )
            let mergedOccurrence = ReminderOccurrence(
                id: mergedIdentifier(for: batch),
                timerUnitID: batch[0].timerUnitID,
                scheduledTime: scheduledTime,
                status: .scheduled
            )
            let request = UNNotificationRequest(identifier: mergedOccurrence.id, content: content, trigger: trigger)

            do {
                try await center.add(request)
                historyStore.record(mergedOccurrence)
                logger.log("scheduled merged notification for \(scheduledTime.formatted(date: .omitted, time: .standard)) with title \(content.title, privacy: .public)")
            } catch {
                logger.error("failed to schedule merged notification for \(scheduledTime.formatted(date: .omitted, time: .standard)): \(error.localizedDescription, privacy: .public)")
            }
        }

        historyStore.cleanup(expiredBefore: Date().addingTimeInterval(TimeInterval(-settings.defaultAutoCleanupDelayMinutes * 60)))
    }

    func cancelNotifications(for timerUnitID: UUID) async {
        await refreshSchedule()
    }

    func triggerQuickTestNotification() async -> Bool {
        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return false }

        let content = UNMutableNotificationContent()
        content.title = "测试提醒"
        content.body = "如果你看到了这条通知，说明提醒链路正常。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let scheduledTime = Date().addingTimeInterval(5)
        let occurrence = ReminderOccurrence(
            id: "quick-test-\(Int(scheduledTime.timeIntervalSince1970))",
            timerUnitID: UUID(),
            scheduledTime: scheduledTime,
            status: .scheduled
        )
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(
            identifier: occurrence.id,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            historyStore.record(occurrence)
            return true
        } catch {
            return false
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }

    private func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            return false
        }
    }

    private func clearPendingRequests() async {
        let requests = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: requests.map(\.identifier))
    }

    private func mergedIdentifier(for batch: [ReminderOccurrence]) -> String {
        let timerIDs = batch.map(\.timerUnitID.uuidString).sorted().joined(separator: "_")
        let timestamp = Int(batch[0].scheduledTime.timeIntervalSince1970)
        return "merged-\(timestamp)-\(timerIDs)"
    }

    private func mergedTitle(for timerUnits: [TimerUnit]) -> String {
        if timerUnits.count == 1 {
            return timerUnits[0].title
        }
        return "\(timerUnits.count) 个提醒"
    }

    private func mergedBody(for timerUnits: [TimerUnit]) -> String {
        if timerUnits.count == 1 {
            return timerUnits[0].body ?? ""
        }

        let titles = timerUnits.map(\.title).filter { !$0.isEmpty }
        return titles.joined(separator: "、")
    }

    private func mergedAlertStyle(for timerUnits: [TimerUnit]) -> AlertStyle {
        if timerUnits.contains(where: { $0.alertStyle == .extended }) {
            return .extended
        }
        if timerUnits.contains(where: { $0.alertStyle == .urgent }) {
            return .urgent
        }
        return .light
    }
}
