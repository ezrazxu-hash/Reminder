import Foundation
import SwiftData

@Model
final class TimerUnitRecord {
    @Attribute(.unique) var id: UUID
    var name: String
    var enabled: Bool

    var startDate: Date
    var endDate: Date?
    var weekdays: [Int]

    var dailyStartMinute: Int
    var dailyEndMinute: Int
    var intervalMinutes: Int

    var alertStyleRawValue: String
    var title: String
    var body: String?

    var autoCleanupEnabled: Bool
    var autoCleanupDelayMinutes: Int
    var updatedAt: Date

    init(timerUnit: TimerUnit) {
        self.id = timerUnit.id
        self.name = timerUnit.name
        self.enabled = timerUnit.enabled
        self.startDate = timerUnit.startDate
        self.endDate = timerUnit.endDate
        self.weekdays = timerUnit.weekdays.sorted()
        self.dailyStartMinute = timerUnit.dailyStartMinute
        self.dailyEndMinute = timerUnit.dailyEndMinute
        self.intervalMinutes = timerUnit.intervalMinutes
        self.alertStyleRawValue = timerUnit.alertStyle.rawValue
        self.title = timerUnit.title
        self.body = timerUnit.body
        self.autoCleanupEnabled = timerUnit.autoCleanupEnabled
        self.autoCleanupDelayMinutes = timerUnit.autoCleanupDelayMinutes
        self.updatedAt = timerUnit.updatedAt
    }

    func apply(_ timerUnit: TimerUnit) {
        name = timerUnit.name
        enabled = timerUnit.enabled
        startDate = timerUnit.startDate
        endDate = timerUnit.endDate
        weekdays = timerUnit.weekdays.sorted()
        dailyStartMinute = timerUnit.dailyStartMinute
        dailyEndMinute = timerUnit.dailyEndMinute
        intervalMinutes = timerUnit.intervalMinutes
        alertStyleRawValue = timerUnit.alertStyle.rawValue
        title = timerUnit.title
        body = timerUnit.body
        autoCleanupEnabled = timerUnit.autoCleanupEnabled
        autoCleanupDelayMinutes = timerUnit.autoCleanupDelayMinutes
        updatedAt = timerUnit.updatedAt
    }

    func toTimerUnit() -> TimerUnit {
        TimerUnit(
            id: id,
            name: name,
            enabled: enabled,
            startDate: startDate,
            endDate: endDate,
            weekdays: Set(weekdays),
            dailyStartMinute: dailyStartMinute,
            dailyEndMinute: dailyEndMinute,
            intervalMinutes: intervalMinutes,
            alertStyle: AlertStyle(rawValue: alertStyleRawValue) ?? .light,
            title: title,
            body: body,
            autoCleanupEnabled: autoCleanupEnabled,
            autoCleanupDelayMinutes: autoCleanupDelayMinutes,
            updatedAt: updatedAt
        )
    }
}
