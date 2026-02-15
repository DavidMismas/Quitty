import Foundation

final class ChartDataService: ChartDataServiceProtocol {
    private let statsService: StatsServiceProtocol

    init(statsService: StatsServiceProtocol) {
        self.statsService = statsService
    }

    func dailySeries(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> [DailyAggregate] {
        statsService.dailyTotals(for: habit, logs: logs, days: days, endingAt: endDate)
    }

    func weeklySeries(for habit: Habit, logs: [LogEntry], weeks: Int, endingAt endDate: Date = .now) -> [WeeklyAggregate] {
        statsService.weeklyTotals(for: habit, logs: logs, weeks: weeks, endingAt: endDate)
    }
}
