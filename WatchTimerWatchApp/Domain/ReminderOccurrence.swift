import Foundation

struct ReminderOccurrence: Identifiable, Equatable {
    enum Status: String {
        case scheduled
        case delivered
        case expired
        case cleaned
    }

    let id: String
    let timerUnitID: UUID
    let scheduledTime: Date
    var status: Status
}
