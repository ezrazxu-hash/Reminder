import Foundation
import XCTest
@testable import WatchTimer

final class OccurrenceCalculatorTests: XCTestCase {
    private var calendar: Calendar!
    private var calculator: OccurrenceCalculator!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calculator = OccurrenceCalculator(calendar: calendar)
    }

    func testOccurrencesIncludeEndTimeWhenExactlyAligned() {
        let timerUnit = makeTimerUnit(
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 10 * 60,
            intervalMinutes: 30,
            weekdays: [2]
        )

        let start = makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0)
        let end = makeDate(year: 2026, month: 3, day: 30, hour: 23, minute: 59)
        let items = calculator.occurrences(for: timerUnit, in: DateInterval(start: start, end: end))

        XCTAssertEqual(items.count, 3)
        XCTAssertEqual(items.map { calendar.component(.hour, from: $0.scheduledTime) }, [9, 9, 10])
        XCTAssertEqual(items.map { calendar.component(.minute, from: $0.scheduledTime) }, [0, 30, 0])
    }

    func testOccurrencesRespectWeekdayFilter() {
        let timerUnit = makeTimerUnit(
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 9 * 60 + 5,
            intervalMinutes: 30,
            weekdays: [2]
        )

        let start = makeDate(year: 2026, month: 3, day: 31, hour: 0, minute: 0)
        let end = makeDate(year: 2026, month: 3, day: 31, hour: 23, minute: 59)
        let items = calculator.occurrences(for: timerUnit, in: DateInterval(start: start, end: end))

        XCTAssertTrue(items.isEmpty)
    }

    func testOccurrencesRespectDateRange() {
        let timerUnit = makeTimerUnit(
            startDate: makeDate(year: 2026, month: 4, day: 1, hour: 0, minute: 0),
            endDate: makeDate(year: 2026, month: 4, day: 2, hour: 0, minute: 0),
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 9 * 60 + 5,
            intervalMinutes: 15,
            weekdays: Set(1...7)
        )

        let start = makeDate(year: 2026, month: 4, day: 3, hour: 0, minute: 0)
        let end = makeDate(year: 2026, month: 4, day: 3, hour: 23, minute: 59)
        let items = calculator.occurrences(for: timerUnit, in: DateInterval(start: start, end: end))

        XCTAssertTrue(items.isEmpty)
    }

    func testDisabledTimerUnitProducesNoOccurrences() {
        var timerUnit = makeTimerUnit(
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 10 * 60,
            intervalMinutes: 30,
            weekdays: [2]
        )
        timerUnit.enabled = false

        let start = makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0)
        let end = makeDate(year: 2026, month: 3, day: 30, hour: 23, minute: 59)
        let items = calculator.occurrences(for: timerUnit, in: DateInterval(start: start, end: end))

        XCTAssertTrue(items.isEmpty)
    }

    func testOccurrencesAcrossMultipleDaysOnlyIncludeMatchingDays() {
        let timerUnit = makeTimerUnit(
            startDate: makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0),
            endDate: makeDate(year: 2026, month: 3, day: 31, hour: 0, minute: 0),
            dailyStartMinute: 9 * 60,
            dailyEndMinute: 9 * 60 + 5,
            intervalMinutes: 5,
            weekdays: [2, 3]
        )

        let start = makeDate(year: 2026, month: 3, day: 30, hour: 0, minute: 0)
        let end = makeDate(year: 2026, month: 4, day: 1, hour: 23, minute: 59)
        let items = calculator.occurrences(for: timerUnit, in: DateInterval(start: start, end: end))

        XCTAssertEqual(items.count, 4)
        XCTAssertEqual(items.map { calendar.component(.day, from: $0.scheduledTime) }, [30, 30, 31, 31])
    }

    private func makeTimerUnit(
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
            enabled: true,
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

    private func makeDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        let components = DateComponents(
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute
        )
        return calendar.date(from: components)!
    }
}
