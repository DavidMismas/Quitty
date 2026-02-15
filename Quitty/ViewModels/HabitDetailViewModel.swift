import Foundation
import Combine
import SwiftData

struct HabitDetailKPIs {
    let baselineAverage: Double
    let currentAverage7d: Double
    let adherencePercent: Double
    let underTargetStreak: Int
    let bestStreak: Int
}

@MainActor
final class HabitDetailViewModel: ObservableObject {
    enum TimeWindow: Int, CaseIterable, Identifiable {
        case days7 = 7
        case days30 = 30
        case days90 = 90

        var id: Int { rawValue }
        var title: String { "\(rawValue)d" }
    }

    @Published var selectedWindow: TimeWindow = .days30
    @Published var editingEntry: LogEntry?

    private let statsService: StatsServiceProtocol
    private let chartService: ChartDataServiceProtocol
    private let loggingService: LoggingServiceProtocol

    init(
        statsService: StatsServiceProtocol,
        chartService: ChartDataServiceProtocol,
        loggingService: LoggingServiceProtocol
    ) {
        self.statsService = statsService
        self.chartService = chartService
        self.loggingService = loggingService
    }

    func kpis(for habit: Habit, logs: [LogEntry]) -> HabitDetailKPIs {
        HabitDetailKPIs(
            baselineAverage: statsService.baselineAverage(for: habit, logs: logs),
            currentAverage7d: statsService.averagePerDay(for: habit, logs: logs, days: 7, endingAt: .now),
            adherencePercent: statsService.adherence(for: habit, logs: logs, days: selectedWindow.rawValue, endingAt: .now).adherence,
            underTargetStreak: statsService.underTargetStreak(for: habit, logs: logs, endingAt: .now),
            bestStreak: statsService.bestUnderTargetStreak(for: habit, logs: logs)
        )
    }

    func dailySeries(for habit: Habit, logs: [LogEntry]) -> [DailyAggregate] {
        chartService.dailySeries(for: habit, logs: logs, days: 30, endingAt: .now)
    }

    func weeklySeries(for habit: Habit, logs: [LogEntry]) -> [WeeklyAggregate] {
        chartService.weeklySeries(for: habit, logs: logs, weeks: 12, endingAt: .now)
    }

    func timeDistribution(for habit: Habit, logs: [LogEntry]) -> [DistributionBucket] {
        statsService.timeOfDayDistribution(for: habit, logs: logs, days: 30, endingAt: .now)
    }

    func weekdayDistribution(for habit: Habit, logs: [LogEntry]) -> [DistributionBucket] {
        statsService.dayOfWeekDistribution(for: habit, logs: logs, days: 30, endingAt: .now)
    }

    func topTriggers(for habit: Habit, logs: [LogEntry]) -> [(tag: String, count: Int)] {
        statsService.topTriggers(for: habit, logs: logs, limit: 3)
    }

    func moodSummary(for habit: Habit, logs: [LogEntry]) -> MoodConsumptionSummary {
        statsService.moodSummary(for: habit, logs: logs, days: 30, endingAt: .now)
    }

    func dailyTarget(for habit: Habit, date: Date = .now) -> Double {
        statsService.dailyTargetEquivalent(for: habit, date: date)
    }

    func weeklyTarget(for habit: Habit, date: Date = .now) -> Double {
        statsService.weeklyTargetEquivalent(for: habit, date: date)
    }

    func delete(entry: LogEntry, in context: ModelContext) {
        loggingService.delete(entry: entry, in: context)
    }

    func update(
        entry: LogEntry,
        amount: Double,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        loggingService.update(
            entry: entry,
            amount: amount,
            timestamp: timestamp,
            triggerTag: triggerTag,
            moodScore: moodScore,
            note: note,
            in: context
        )
    }
}
