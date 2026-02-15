import Foundation
import SwiftData

struct AdherenceResult {
    let adherence: Double
    let underTargetDays: Int
    let totalEvaluatedDays: Int
}

struct DailyAggregate: Identifiable {
    let id = UUID()
    let date: Date
    let total: Double
    let movingAverage: Double?
}

struct WeeklyAggregate: Identifiable {
    let id = UUID()
    let weekStart: Date
    let total: Double
}

struct DistributionBucket: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
}

struct HabitKPIs {
    let adherence7d: Double
    let average7d: Double
    let underTargetStreak: Int
    let remainingToday: Double
    let todayProgress: Double
}

struct MoodConsumptionSummary {
    let avgLowMood: Double?
    let avgMidMood: Double?
    let avgHighMood: Double?
    let summary: String
}

struct HabitReminderStatus {
    var dailyEnabled: Bool
    var dailyHour: Int?
    var dailyMinute: Int?
    var patternEnabled: Bool
    var patternHour: Int?
    var patternMinute: Int?

    static let empty = HabitReminderStatus(
        dailyEnabled: false,
        dailyHour: nil,
        dailyMinute: nil,
        patternEnabled: false,
        patternHour: nil,
        patternMinute: nil
    )
}

@MainActor
protocol LoggingServiceProtocol {
    func quickAdd(to habit: Habit, timestamp: Date, in context: ModelContext)
    func addConsumption(to habit: Habit, amount: Double, timestamp: Date, triggerTag: String?, moodScore: Int?, note: String?, in context: ModelContext)
    func addUrge(to habit: Habit, timestamp: Date, triggerTag: String?, moodScore: Int?, note: String?, in context: ModelContext)
    func update(entry: LogEntry, amount: Double, timestamp: Date, triggerTag: String?, moodScore: Int?, note: String?, in context: ModelContext)
    func delete(entry: LogEntry, in context: ModelContext)
    func startDurationSession(for habit: Habit, at start: Date)
    func stopDurationSession(for habit: Habit, at end: Date, in context: ModelContext) -> LogEntry?
    func activeSessionStart(for habit: Habit) -> Date?
}

protocol StatsServiceProtocol {
    func logs(for habit: Habit, from logs: [LogEntry]) -> [LogEntry]
    func dailyTotals(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> [DailyAggregate]
    func weeklyTotals(for habit: Habit, logs: [LogEntry], weeks: Int, endingAt endDate: Date) -> [WeeklyAggregate]
    func adherence(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> AdherenceResult
    func averagePerDay(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> Double
    func baselineAverage(for habit: Habit, logs: [LogEntry]) -> Double
    func underTargetStreak(for habit: Habit, logs: [LogEntry], endingAt endDate: Date) -> Int
    func bestUnderTargetStreak(for habit: Habit, logs: [LogEntry]) -> Int
    func remainingAllowanceToday(for habit: Habit, logs: [LogEntry], now: Date) -> Double
    func progressToDailyTarget(for habit: Habit, logs: [LogEntry], now: Date) -> Double
    func dailyTargetEquivalent(for habit: Habit, date: Date) -> Double
    func weeklyTargetEquivalent(for habit: Habit, date: Date) -> Double
    func timeOfDayDistribution(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> [DistributionBucket]
    func dayOfWeekDistribution(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> [DistributionBucket]
    func topTriggers(for habit: Habit, logs: [LogEntry], limit: Int) -> [(tag: String, count: Int)]
    func moodSummary(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> MoodConsumptionSummary
    func volatility(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> Double
    func variabilityLabel(for stdDev: Double, dailyTarget: Double) -> String
}

struct TaperStepDraft: Identifiable, Equatable {
    let id = UUID()
    let weekIndex: Int
    let startDate: Date
    let targetValue: Double
}

protocol TaperServiceProtocol {
    func generateSteps(baseline: Double, target: Double, pacePercentPerWeek: Double, startDate: Date, targetDate: Date?) -> [TaperStepDraft]
    @MainActor
    func applyPlan(to habit: Habit, pacePercentPerWeek: Double, startDate: Date, targetDate: Date?, in context: ModelContext) -> TaperPlan
    func currentStep(for plan: TaperPlan, on date: Date) -> TaperStep?
    func nextReductionDate(for plan: TaperPlan, on date: Date) -> Date?
}

@MainActor
protocol InsightServiceProtocol {
    func generateAndPersistWeeklyInsight(for habit: Habit, logs: [LogEntry], in context: ModelContext) async -> Insight
}

protocol ChartDataServiceProtocol {
    func dailySeries(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date) -> [DailyAggregate]
    func weeklySeries(for habit: Habit, logs: [LogEntry], weeks: Int, endingAt endDate: Date) -> [WeeklyAggregate]
}

@MainActor
protocol NotificationServiceProtocol {
    func requestAuthorization() async -> Bool
    func notificationsEnabled() async -> Bool
    func scheduleDailyCheckIn(for habit: Habit, hour: Int, minute: Int) async -> Bool
    func schedulePredictedTrigger(for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>?) async -> Bool
    func removeNotification(for habit: Habit, type: ReminderScheduleType)
    func removeNotifications(for habit: Habit)
    func reminderStatus(for habits: [Habit]) async -> [UUID: HabitReminderStatus]
}

protocol ExportServiceProtocol {
    func exportHabitsAsJSON(habits: [Habit], logs: [LogEntry], insights: [Insight], taperPlans: [TaperPlan]) throws -> URL
    func exportHabitLogsAsCSV(habit: Habit, logs: [LogEntry]) throws -> URL
}
