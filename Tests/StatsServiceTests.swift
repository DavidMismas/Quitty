import XCTest
@testable import Quitty

final class StatsServiceTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    func testAdherenceUsesDaysUnderTarget() {
        let service = StatsService()
        let habit = makeHabit(target: 2)
        let endDate = date(2026, 2, 14)

        // Totals over 7 days (oldest -> newest): 1,3,2,1,4,0,2 => 5 under target.
        let amounts: [Double] = [1, 3, 2, 1, 4, 0, 2]
        let logs = makeLogs(habit: habit, endingAt: endDate, amounts: amounts)

        let result = service.adherence(for: habit, logs: logs, days: 7, endingAt: endDate)

        XCTAssertEqual(result.underTargetDays, 5)
        XCTAssertEqual(result.totalEvaluatedDays, 7)
        XCTAssertEqual(result.adherence, 71.428, accuracy: 0.01)
    }

    func testWeeklyAggregationReturnsExpectedTotals() {
        let service = StatsService()
        let habit = makeHabit(target: 2)
        let endDate = date(2026, 2, 14) // Saturday

        let amounts = Array(repeating: 1.0, count: 14)
        let logs = makeLogs(habit: habit, endingAt: endDate, amounts: amounts)

        let weekly = service.weeklyTotals(for: habit, logs: logs, weeks: 2, endingAt: endDate)

        XCTAssertEqual(weekly.count, 2)
        XCTAssertEqual(weekly[0].total, 7, accuracy: 0.001)
        XCTAssertEqual(weekly[1].total, 7, accuracy: 0.001)
    }

    func testDailyMovingAverageCalculatesSevenDayWindow() {
        let service = StatsService()
        let habit = makeHabit(target: 10)
        let endDate = date(2026, 2, 14)

        let amounts: [Double] = [1, 2, 3, 4, 5, 6, 7]
        let logs = makeLogs(habit: habit, endingAt: endDate, amounts: amounts)

        let daily = service.dailyTotals(for: habit, logs: logs, days: 7, endingAt: endDate)

        XCTAssertNil(daily[0].movingAverage)
        XCTAssertNil(daily[5].movingAverage)
        XCTAssertEqual(daily[6].movingAverage ?? 0, 4.0, accuracy: 0.001)
    }

    private func makeHabit(target: Double) -> Habit {
        Habit(
            name: "Coffee",
            presetType: .coffee,
            iconName: "cup.and.saucer.fill",
            colorKey: "accent",
            measurementType: .countPerDay,
            baselineValue: 3,
            goalMode: .reduce,
            targetValue: target,
            startDate: date(2026, 1, 1),
            baselinePhaseDays: 0,
            defaultQuickAddAmount: 1,
            notes: nil
        )
    }

    private func makeLogs(habit: Habit, endingAt endDate: Date, amounts: [Double]) -> [LogEntry] {
        amounts.enumerated().map { index, amount in
            let dayOffset = amounts.count - 1 - index
            let timestamp = calendar.date(byAdding: .day, value: -dayOffset, to: endDate) ?? endDate
            return LogEntry(
                habit: habit,
                timestamp: timestamp,
                amount: amount,
                unit: .cups,
                entryType: .consumption,
                triggerTag: nil,
                moodScore: nil,
                note: nil
            )
        }
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }
}
