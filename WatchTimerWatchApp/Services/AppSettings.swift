import Foundation

enum SchedulingMode {
    case watchLocalOnly
    case phonePrimaryWatchAssist
}

struct AppSettings {
    let maxTimerUnits: Int = 12
    let scheduleWindowHours: Int = 24
    let maxPendingNotificationRequests: Int = 64
    let defaultIntervalMinutes: Int = 60
    let defaultAutoCleanupDelayMinutes: Int = 10
    let schedulingMode: SchedulingMode = .watchLocalOnly
}
