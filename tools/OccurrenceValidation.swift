import Foundation

enum AlertStyle: String, CaseIterable, Identifiable, Codable {
    case light
    case urgent
    case extended

    var id: String { rawValue }
}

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

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !weekdays.isEmpty &&
        intervalMinutes > 0 &&
        dailyStartMinute < dailyEndMinute &&
        (endDate == nil || endDate! >= startDate)
    }
}

struct ReminderOccurrence: Identifiable, Equatable, Codable {
    enum Status: String, Codable {
        case scheduled
        case delivered
        case cleaned
    }

    let id: String
    let timerUnitID: UUID
    let scheduledTime: Date
    var status: Status
}

struct OccurrenceCalculator {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func occurrences(for timerUnit: TimerUnit, in window: DateInterval) -> [ReminderOccurrence] {
        guard timerUnit.enabled, timerUnit.isValid else { return [] }

        let dayStart = calendar.startOfDay(for: window.start)
        let lastDay = calendar.startOfDay(for: window.end)
        let days = calendar.dateComponents([.day], from: dayStart, to: lastDay).day ?? 0

        return (0...days).compactMap { calendar.date(byAdding: .day, value: $0, to: dayStart) }
            .flatMap { occurrences(for: timerUnit, on: $0, window: window) }
    }

    private func occurrences(for timerUnit: TimerUnit, on day: Date, window: DateInterval) -> [ReminderOccurrence] {
        guard matchesDateRange(timerUnit, day: day), matchesWeekday(timerUnit, day: day) else { return [] }

        var minute = timerUnit.dailyStartMinute
        var result: [ReminderOccurrence] = []

        while minute <= timerUnit.dailyEndMinute {
            guard let scheduledTime = calendar.date(
                bySettingHour: minute / 60,
                minute: minute % 60,
                second: 0,
                of: day
            ) else {
                minute += timerUnit.intervalMinutes
                continue
            }

            if window.contains(scheduledTime) {
                result.append(
                    ReminderOccurrence(
                        id: "\(timerUnit.id.uuidString)-\(Int(scheduledTime.timeIntervalSince1970))",
                        timerUnitID: timerUnit.id,
                        scheduledTime: scheduledTime,
                        status: .scheduled
                    )
                )
            }

            minute += timerUnit.intervalMinutes
        }

        return result
    }

    private func matchesDateRange(_ timerUnit: TimerUnit, day: Date) -> Bool {
        let normalized = calendar.startOfDay(for: day)
        let start = calendar.startOfDay(for: timerUnit.startDate)
        guard normalized >= start else { return false }
        if let endDate = timerUnit.endDate {
            return normalized <= calendar.startOfDay(for: endDate)
        }
        return true
    }

    private func matchesWeekday(_ timerUnit: TimerUnit, day: Date) -> Bool {
        timerUnit.weekdays.contains(calendar.component(.weekday, from: day))
    }
}

struct ValidationCase {
    let id: String
    let description: String
    let run: () -> Bool
}

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(secondsFromGMT: 0)!
let calculator = OccurrenceCalculator(calendar: calendar)

func makeDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
    calendar.date(from: DateComponents(
        timeZone: TimeZone(secondsFromGMT: 0),
        year: year,
        month: month,
        day: day,
        hour: hour,
        minute: minute
    ))!
}

func makeTimerUnit(
    enabled: Bool = true,
    startDate: Date = Date(timeIntervalSince1970: 0),
    endDate: Date? = nil,
    dailyStartMinute: Int,
    dailyEndMinute: Int,
    intervalMinutes: Int,
    weekdays: Set<Int>
) -> TimerUnit {
    TimerUnit(
        id: UUID(),
        name: "Test",
        enabled: enabled,
        startDate: startDate,
        endDate: endDate,
        weekdays: weekdays,
        dailyStartMinute: dailyStartMinute,
        dailyEndMinute: dailyEndMinute,
        intervalMinutes: intervalMinutes,
        alertStyle: .light,
        title: "Title",
        body: nil,
        autoCleanupEnabled: true,
        autoCleanupDelayMinutes: 10,
        updatedAt: Date()
    )
}

let validations: [ValidationCase] = [
    ValidationCase(id: "TC-003", description: "结束时间边界包含") {
        let timerUnit = makeTimerUnit(dailyStartMinute: 540, dailyEndMinute: 600, intervalMinutes: 30, weekdays: [2])
        let items = calculator.occurrences(
            for: timerUnit,
            in: DateInterval(start: makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0),
                             end: makeDate(year: 2026, month: 3, day: 30, hour: 23, minute: 59))
        )
        return items.count == 3
    },
    ValidationCase(id: "TC-004", description: "星期过滤") {
        let timerUnit = makeTimerUnit(dailyStartMinute: 540, dailyEndMinute: 545, intervalMinutes: 30, weekdays: [2])
        let items = calculator.occurrences(
            for: timerUnit,
            in: DateInterval(start: makeDate(year: 2026, month: 3, day: 31, hour: 0, minute: 0),
                             end: makeDate(year: 2026, month: 3, day: 31, hour: 23, minute: 59))
        )
        return items.isEmpty
    },
    ValidationCase(id: "TC-005", description: "日期范围过滤") {
        let timerUnit = makeTimerUnit(
            startDate: makeDate(year: 2026, month: 4, day: 1, hour: 0, minute: 0),
            endDate: makeDate(year: 2026, month: 4, day: 2, hour: 0, minute: 0),
            dailyStartMinute: 540,
            dailyEndMinute: 545,
            intervalMinutes: 15,
            weekdays: Set(1...7)
        )
        let items = calculator.occurrences(
            for: timerUnit,
            in: DateInterval(start: makeDate(year: 2026, month: 4, day: 3, hour: 0, minute: 0),
                             end: makeDate(year: 2026, month: 4, day: 3, hour: 23, minute: 59))
        )
        return items.isEmpty
    },
    ValidationCase(id: "TC-006", description: "禁用单元不生成 occurrence") {
        let timerUnit = makeTimerUnit(enabled: false, dailyStartMinute: 540, dailyEndMinute: 600, intervalMinutes: 30, weekdays: [2])
        let items = calculator.occurrences(
            for: timerUnit,
            in: DateInterval(start: makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0),
                             end: makeDate(year: 2026, month: 3, day: 30, hour: 23, minute: 59))
        )
        return items.isEmpty
    },
    ValidationCase(id: "TC-007", description: "跨多天窗口仅命中匹配日期") {
        let timerUnit = makeTimerUnit(
            startDate: makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0),
            endDate: makeDate(year: 2026, month: 3, day: 31, hour: 0, minute: 0),
            dailyStartMinute: 540,
            dailyEndMinute: 545,
            intervalMinutes: 5,
            weekdays: [2, 3]
        )
        let items = calculator.occurrences(
            for: timerUnit,
            in: DateInterval(start: makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0),
                             end: makeDate(year: 2026, month: 4, day: 1, hour: 23, minute: 59))
        )
        let days = items.map { calendar.component(.day, from: $0.scheduledTime) }
        return items.count == 4 && days == [30, 30, 31, 31]
    },
]

let results = validations.map { ($0.id, $0.description, $0.run()) }
for result in results {
    print("\(result.0) \(result.1): \(result.2 ? "PASS" : "FAIL")")
}

if results.contains(where: { !$0.2 }) {
    exit(1)
}
