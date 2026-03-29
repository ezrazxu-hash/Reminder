import Foundation
import SwiftData

@Model
final class ReminderHistoryRecord {
    @Attribute(.unique) var id: String
    var timerUnitID: UUID
    var scheduledTime: Date
    var statusRawValue: String

    init(occurrence: ReminderOccurrence) {
        self.id = occurrence.id
        self.timerUnitID = occurrence.timerUnitID
        self.scheduledTime = occurrence.scheduledTime
        self.statusRawValue = occurrence.status.rawValue
    }

    func apply(_ occurrence: ReminderOccurrence) {
        timerUnitID = occurrence.timerUnitID
        scheduledTime = occurrence.scheduledTime
        statusRawValue = occurrence.status.rawValue
    }

    func toOccurrence() -> ReminderOccurrence {
        ReminderOccurrence(
            id: id,
            timerUnitID: timerUnitID,
            scheduledTime: scheduledTime,
            status: ReminderOccurrence.Status(rawValue: statusRawValue) ?? .scheduled
        )
    }
}
