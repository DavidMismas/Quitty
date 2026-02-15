import Foundation

final class RuleBasedInsightEngine: InsightEngine {
    private let statsService: StatsServiceProtocol

    init(statsService: StatsServiceProtocol) {
        self.statsService = statsService
    }

    func generateWeeklyReport(for habit: Habit, logs: [LogEntry]) async -> InsightReport {
        let end = Date().startOfDay
        let start = Calendar.current.date(byAddingDays: -13, to: end)
        let habitLogs = statsService.logs(for: habit, from: logs)
        let windowLogs = habitLogs.filter { $0.timestamp >= start && $0.timestamp <= end.addingTimeInterval(86_399) }

        var findings: [String] = []
        var evidence: [String] = []
        var suggestions: [String] = []

        addTimeOfDayCluster(habit: habit, logs: windowLogs, findings: &findings, evidence: &evidence, suggestions: &suggestions)
        addDayOfWeekPeak(habit: habit, logs: windowLogs, findings: &findings, evidence: &evidence, suggestions: &suggestions)
        addAdherenceTrend(habit: habit, logs: logs, end: end, findings: &findings, evidence: &evidence, suggestions: &suggestions)
        addReboundPattern(habit: habit, logs: logs, end: end, findings: &findings, evidence: &evidence, suggestions: &suggestions)

        if findings.isEmpty {
            findings.append("Your pattern stayed fairly steady in the last 14 days.")
            evidence.append("No single time of day or day of week stood out as a clear spike.")
            suggestions.append("Keep the same goal for one more week and keep logging triggers for clearer patterns.")
        }

        let summary: String
        if habit.measurementType.isWeekly {
            summary = "Built from your on-device logs using clear rules and weekly goal checks."
        } else {
            summary = "Built from your on-device logs using clear rules and concrete counts."
        }

        return InsightReport(
            title: "Weekly Habit Check-In",
            summary: summary,
            findings: Array(findings.prefix(3)),
            evidencePoints: Array(evidence.prefix(6)),
            recommendations: Array(suggestions.prefix(3)),
            dataWindowStart: start,
            dataWindowEnd: end,
            engineType: .ruleBased,
            confidence: confidence(for: windowLogs.count)
        )
    }

    private func addTimeOfDayCluster(
        habit: Habit,
        logs: [LogEntry],
        findings: inout [String],
        evidence: inout [String],
        suggestions: inout [String]
    ) {
        let consumption = logs.filter { $0.entryType == .consumption }
        guard !consumption.isEmpty else { return }

        let buckets = Dictionary(grouping: consumption) { hourBucket(for: $0.timestamp.hourOfDay) }
            .mapValues(\.count)
            .sorted { $0.value > $1.value }

        guard let top = buckets.first else { return }
        let share = Double(top.value) / Double(consumption.count)

        if share >= 0.35 {
            findings.append("Most entries happened in the \(top.key) time range.")
            evidence.append("\(top.value) of \(consumption.count) entries (\((share * 100).formattedValue(maxFractionDigits: 0))%) happened in \(top.key).")
            suggestions.append("Try a 7-day test: plan a replacement routine right before \(top.key).")
        }
    }

    private func addDayOfWeekPeak(
        habit: Habit,
        logs: [LogEntry],
        findings: inout [String],
        evidence: inout [String],
        suggestions: inout [String]
    ) {
        let distribution = statsService.dayOfWeekDistribution(for: habit, logs: logs, days: 14, endingAt: .now)
        guard let peak = distribution.max(by: { $0.value < $1.value }) else { return }

        let mean = distribution.reduce(0) { $0 + $1.value } / Double(max(1, distribution.count))
        guard peak.value > mean * 1.25, peak.value > 0 else { return }

        findings.append("\(peak.label) is your highest day this period.")
        evidence.append("\(peak.label) total was \(peak.value.formattedWithUnit(habit.displayUnit)) vs a 14-day weekday average of \(mean.formattedWithUnit(habit.displayUnit)).")
        suggestions.append("Add a simple if-then plan for \(peak.label): if a craving shows up, wait 10 minutes before deciding.")
    }

    private func addAdherenceTrend(
        habit: Habit,
        logs: [LogEntry],
        end: Date,
        findings: inout [String],
        evidence: inout [String],
        suggestions: inout [String]
    ) {
        if habit.measurementType.isWeekly {
            let recentWeeks = statsService.weeklyTotals(for: habit, logs: logs, weeks: 4, endingAt: end)
            let priorEnd = Calendar.current.date(byAddingWeeks: -4, to: end)
            let priorWeeks = statsService.weeklyTotals(for: habit, logs: logs, weeks: 4, endingAt: priorEnd)
            let recentRate = weeklyOnTargetRate(for: habit, weeks: recentWeeks)
            let priorRate = weeklyOnTargetRate(for: habit, weeks: priorWeeks)
            let delta = recentRate - priorRate

            if delta <= -15 {
                findings.append("You had fewer on-target weeks recently.")
                evidence.append("On-target rate moved from \(priorRate.formattedValue(maxFractionDigits: 0))% to \(recentRate.formattedValue(maxFractionDigits: 0))% (\(delta.formattedValue()) points).")
                suggestions.append("Try easing the weekly goal by 10% for 2 weeks, then check if on-target weeks improve.")
            }
        } else {
            let recent = statsService.adherence(for: habit, logs: logs, days: 7, endingAt: end)
            let priorEnd = Calendar.current.date(byAddingDays: -7, to: end)
            let prior = statsService.adherence(for: habit, logs: logs, days: 7, endingAt: priorEnd)
            let delta = recent.adherence - prior.adherence

            if delta <= -15 {
                findings.append("You had fewer on-target days this week.")
                evidence.append("On-target rate moved from \(prior.adherence.formattedValue(maxFractionDigits: 0))% to \(recent.adherence.formattedValue(maxFractionDigits: 0))% (\(delta.formattedValue()) points).")
                suggestions.append("Try easing the goal by 10% for 7 days, then check if on-target days improve.")
            }
        }
    }

    private func addReboundPattern(
        habit: Habit,
        logs: [LogEntry],
        end: Date,
        findings: inout [String],
        evidence: inout [String],
        suggestions: inout [String]
    ) {
        if habit.measurementType.isWeekly {
            let weekly = statsService.weeklyTotals(for: habit, logs: logs, weeks: 12, endingAt: end)
            guard weekly.count > 1 else { return }

            var rebounds = 0
            for index in 0..<(weekly.count - 1) {
                let thisWeek = weekly[index]
                let nextWeek = weekly[index + 1]
                let thisTarget = statsService.weeklyTargetEquivalent(for: habit, date: thisWeek.weekStart)
                let nextTarget = statsService.weeklyTargetEquivalent(for: habit, date: nextWeek.weekStart)

                if thisWeek.total <= thisTarget && nextWeek.total > nextTarget {
                    rebounds += 1
                }
            }

            if rebounds >= 1 {
                findings.append("A bounce-back pattern appeared after on-target weeks.")
                evidence.append("\(rebounds) week-to-week transitions went from at-or-below goal to above goal in the last 12 weeks.")
                suggestions.append("Add a next-week guardrail: set your weekly goal reminder at the start of the week.")
            }
        } else {
            let daily = statsService.dailyTotals(for: habit, logs: logs, days: 14, endingAt: end)
            guard daily.count > 1 else { return }

            var rebounds = 0
            for index in 0..<(daily.count - 1) {
                let today = daily[index]
                let next = daily[index + 1]
                let todayTarget = statsService.dailyTargetEquivalent(for: habit, date: today.date)
                let nextTarget = statsService.dailyTargetEquivalent(for: habit, date: next.date)

                if today.total <= todayTarget && next.total > nextTarget {
                    rebounds += 1
                }
            }

            if rebounds >= 2 {
                findings.append("A bounce-back pattern appeared after good days.")
                evidence.append("\(rebounds) day-to-day transitions went from at-or-below goal to above goal in the last 14 days.")
                suggestions.append("Add a next-day guardrail: keep tomorrow's goal visible with a morning reminder.")
            }
        }
    }

    private func weeklyOnTargetRate(for habit: Habit, weeks: [WeeklyAggregate]) -> Double {
        guard !weeks.isEmpty else { return 0 }
        let onTarget = weeks.filter { week in
            let target = statsService.weeklyTargetEquivalent(for: habit, date: week.weekStart)
            return week.total <= target
        }.count
        return Double(onTarget) / Double(weeks.count) * 100
    }

    private func hourBucket(for hour: Int) -> String {
        switch hour {
        case 5..<12: "morning (5-11)"
        case 12..<17: "afternoon (12-4)"
        case 17..<22: "evening (5-9)"
        default: "late night (10-4)"
        }
    }

    private func confidence(for count: Int) -> Double {
        switch count {
        case 0..<8: 0.35
        case 8..<20: 0.6
        default: 0.82
        }
    }
}
