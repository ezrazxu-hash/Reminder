import Foundation

struct TimerUnit: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    var enabled: Bool

    var startDate: Date
    var endDate: Date?
    var weekdays: Set<Int>

    var dailyStartMinute: Int
    var dailyEndMinute: Int
    var intervalMinutes: Int

    var alertStyle: AlertStyle
    var title: String
    var body: String?

    var autoCleanupEnabled: Bool
    var autoCleanupDelayMinutes: Int

    var updatedAt: Date

    var summary: String {
        let weekdayText = weekdays.count == 7 ? "每天" : "自定义"
        return "\(weekdayText) \(Self.format(minutes: dailyStartMinute))-\(Self.format(minutes: dailyEndMinute)) 每\(intervalMinutes)分钟"
    }

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !weekdays.isEmpty &&
        intervalMinutes > 0 &&
        dailyStartMinute < dailyEndMinute &&
        (endDate == nil || endDate! >= startDate)
    }

    static func format(minutes: Int) -> String {
        let hour = minutes / 60
        let minute = minutes % 60
        return String(format: "%02d:%02d", hour, minute)
    }
}

extension Array where Element == TimerUnit {
    static var sampleData: [TimerUnit] {
        [
            TimerUnit(
                id: UUID(uuidString: "A3E9D0A0-9842-4E37-8D36-5188940CF001")!,
                name: "工作日喝水",
                enabled: true,
                startDate: Date(),
                endDate: nil,
                weekdays: [2, 3, 4, 5, 6],
                dailyStartMinute: 9 * 60,
                dailyEndMinute: 18 * 60,
                intervalMinutes: 30,
                alertStyle: .light,
                title: "喝水一下",
                body: "起来活动 1 分钟",
                autoCleanupEnabled: true,
                autoCleanupDelayMinutes: 10,
                updatedAt: Date()
            )
        ]
    }
}

struct TimerUnitSyncEnvelope: Codable {
    let sourceDevice: String
    let snapshotDate: Date
    let timerUnits: [TimerUnit]
}
