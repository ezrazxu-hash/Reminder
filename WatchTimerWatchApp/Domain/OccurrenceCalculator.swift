import Foundation

struct OccurrenceCalculator {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func occurrences(
        for timerUnit: TimerUnit,
        in window: DateInterval
    ) -> [ReminderOccurrence] {
        guard timerUnit.enabled, timerUnit.isValid else { return [] }

        let dayStart = calendar.startOfDay(for: window.start)
        let lastDay = calendar.startOfDay(for: window.end)
        let days = calendar.dateComponents([.day], from: dayStart, to: lastDay).day ?? 0

        return (0...days).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: dayStart)
        }
        .flatMap { day in
            occurrences(for: timerUnit, on: day, window: window)
        }
    }

    private func occurrences(
        for timerUnit: TimerUnit,
        on day: Date,
        window: DateInterval
    ) -> [ReminderOccurrence] {
        guard matchesDateRange(timerUnit, day: day), matchesWeekday(timerUnit, day: day) else {
            return []
        }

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
                        id: notificationID(timerUnitID: timerUnit.id, scheduledTime: scheduledTime),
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
        let weekday = calendar.component(.weekday, from: day)
        return timerUnit.weekdays.contains(weekday)
    }

    private func notificationID(timerUnitID: UUID, scheduledTime: Date) -> String {
        "\(timerUnitID.uuidString)-\(Int(scheduledTime.timeIntervalSince1970))"
    }
}
