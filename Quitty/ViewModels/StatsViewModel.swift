import Foundation
import Combine
import SwiftData

struct HabitStatsSnapshot {
    let totalAllTime: Double
    let average30d: Double
    let bestWeek: Double
    let adherence30d: Double
    let volatility: Double
    let variabilityLabel: String
}

@MainActor
final class StatsViewModel: ObservableObject {
    @Published var shareURL: URL?

    private let statsService: StatsServiceProtocol
    private let exportService: ExportServiceProtocol

    init(statsService: StatsServiceProtocol, exportService: ExportServiceProtocol) {
        self.statsService = statsService
        self.exportService = exportService
    }

    func snapshot(for habit: Habit, logs: [LogEntry]) -> HabitStatsSnapshot {
        let habitLogs = statsService.logs(for: habit, from: logs)
        let totalAll = habitLogs.filter { $0.entryType == .consumption }.reduce(0) { $0 + $1.amount }
        let weekly = statsService.weeklyTotals(for: habit, logs: logs, weeks: 12, endingAt: .now)
        let bestWeek = weekly.map(\.total).min() ?? 0

        let avg30: Double
        let adherence: Double
        let stdDev: Double
        let variability: String

        if habit.measurementType.isWeekly {
            let totals = weekly.map(\.total)
            avg30 = totals.isEmpty ? 0 : totals.reduce(0, +) / Double(totals.count)
            adherence = weeklyAdherence(for: habit, weekly: weekly)
            stdDev = totals.standardDeviation
            let weeklyTarget = statsService.weeklyTargetEquivalent(for: habit, date: .now)
            variability = statsService.variabilityLabel(for: stdDev, dailyTarget: weeklyTarget)
        } else {
            avg30 = statsService.averagePerDay(for: habit, logs: logs, days: 30, endingAt: .now)
            adherence = statsService.adherence(for: habit, logs: logs, days: 30, endingAt: .now).adherence
            stdDev = statsService.volatility(for: habit, logs: logs, days: 30, endingAt: .now)
            let dailyTarget = statsService.dailyTargetEquivalent(for: habit, date: .now)
            variability = statsService.variabilityLabel(for: stdDev, dailyTarget: dailyTarget)
        }

        return HabitStatsSnapshot(
            totalAllTime: totalAll,
            average30d: avg30,
            bestWeek: bestWeek,
            adherence30d: adherence,
            volatility: stdDev,
            variabilityLabel: variability
        )
    }

    private func weeklyAdherence(for habit: Habit, weekly: [WeeklyAggregate]) -> Double {
        guard !weekly.isEmpty else { return 0 }

        let baselineEnd = Calendar.current.date(byAddingDays: habit.baselinePhaseDays, to: habit.startDate.startOfDay)
        let evaluated = weekly.filter { $0.weekStart >= baselineEnd.weekStart }
        guard !evaluated.isEmpty else { return 0 }

        let onTarget = evaluated.filter { week in
            let target = statsService.weeklyTargetEquivalent(for: habit, date: week.weekStart)
            return week.total <= target
        }.count

        return Double(onTarget) / Double(evaluated.count) * 100
    }

    func exportAllData(habits: [Habit], logs: [LogEntry], insights: [Insight], taperPlans: [TaperPlan]) {
        do {
            shareURL = try exportService.exportHabitsAsJSON(
                habits: habits,
                logs: logs,
                insights: insights,
                taperPlans: taperPlans
            )
        } catch {
            assertionFailure("JSON export failed: \(error)")
        }
    }

    func exportCSV(for habit: Habit, logs: [LogEntry]) {
        do {
            shareURL = try exportService.exportHabitLogsAsCSV(habit: habit, logs: logs)
        } catch {
            assertionFailure("CSV export failed: \(error)")
        }
    }
}
