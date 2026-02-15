import Foundation
import Combine
import SwiftData

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var customLogHabit: Habit?
    @Published var urgeLogHabit: Habit?

    private let loggingService: LoggingServiceProtocol
    private let statsService: StatsServiceProtocol

    init(loggingService: LoggingServiceProtocol, statsService: StatsServiceProtocol) {
        self.loggingService = loggingService
        self.statsService = statsService
    }

    func kpis(for habit: Habit, logs: [LogEntry]) -> HabitKPIs {
        let adherence = statsService.adherence(for: habit, logs: logs, days: 7, endingAt: .now)
        let average = statsService.averagePerDay(for: habit, logs: logs, days: 7, endingAt: .now)
        let streak = statsService.underTargetStreak(for: habit, logs: logs, endingAt: .now)
        let remaining = statsService.remainingAllowanceToday(for: habit, logs: logs, now: .now)
        let progress = statsService.progressToDailyTarget(for: habit, logs: logs, now: .now)

        return HabitKPIs(
            adherence7d: adherence.adherence,
            average7d: average,
            underTargetStreak: streak,
            remainingToday: remaining,
            todayProgress: progress
        )
    }

    func quickAdd(habit: Habit, in context: ModelContext) {
        loggingService.quickAdd(to: habit, timestamp: .now, in: context)
    }

    func addCustom(
        habit: Habit,
        amount: Double,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        loggingService.addConsumption(
            to: habit,
            amount: amount,
            timestamp: timestamp,
            triggerTag: triggerTag,
            moodScore: moodScore,
            note: note,
            in: context
        )
    }

    func addUrge(
        habit: Habit,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        loggingService.addUrge(
            to: habit,
            timestamp: timestamp,
            triggerTag: triggerTag,
            moodScore: moodScore,
            note: note,
            in: context
        )
    }

    func startTimer(for habit: Habit) {
        loggingService.startDurationSession(for: habit, at: .now)
        objectWillChange.send()
    }

    func stopTimer(for habit: Habit, in context: ModelContext) {
        _ = loggingService.stopDurationSession(for: habit, at: .now, in: context)
        objectWillChange.send()
    }

    func hasActiveTimer(for habit: Habit) -> Bool {
        loggingService.activeSessionStart(for: habit) != nil
    }
}
