import Foundation

final class StatsService: StatsServiceProtocol {
    func logs(for habit: Habit, from logs: [LogEntry]) -> [LogEntry] {
        logs.filter { $0.habit?.id == habit.id }
    }

    func dailyTotals(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> [DailyAggregate] {
        guard days > 0 else { return [] }
        let filtered = consumptionLogs(for: habit, from: logs)
        let start = Calendar.current.date(byAddingDays: -(days - 1), to: endDate.startOfDay)
        let totalsByDay = Dictionary(grouping: filtered) { $0.timestamp.startOfDay }
            .mapValues { $0.reduce(0) { $0 + $1.amount } }

        let series = (0..<days).map { dayOffset in
            let date = Calendar.current.date(byAddingDays: dayOffset, to: start)
            return totalsByDay[date.startOfDay] ?? 0
        }

        let moving = series.movingAverage(window: 7)

        return (0..<days).map { dayOffset in
            let date = Calendar.current.date(byAddingDays: dayOffset, to: start)
            return DailyAggregate(date: date, total: series[dayOffset], movingAverage: moving[dayOffset])
        }
    }

    func weeklyTotals(for habit: Habit, logs: [LogEntry], weeks: Int, endingAt endDate: Date = .now) -> [WeeklyAggregate] {
        guard weeks > 0 else { return [] }
        let filtered = consumptionLogs(for: habit, from: logs)
        let currentWeekStart = endDate.weekStart
        let startWeek = Calendar.current.date(byAddingWeeks: -(weeks - 1), to: currentWeekStart)

        let totalsByWeek = Dictionary(grouping: filtered) { $0.timestamp.weekStart }
            .mapValues { $0.reduce(0) { $0 + $1.amount } }

        return (0..<weeks).map { offset in
            let weekStart = Calendar.current.date(byAddingWeeks: offset, to: startWeek)
            return WeeklyAggregate(weekStart: weekStart, total: totalsByWeek[weekStart] ?? 0)
        }
    }

    func adherence(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> AdherenceResult {
        let daily = dailyTotals(for: habit, logs: logs, days: days, endingAt: endDate)
        var underTarget = 0
        var evaluated = 0

        for day in daily {
            if isBaselineDay(for: habit, date: day.date) {
                continue
            }
            evaluated += 1
            if day.total <= dailyTargetEquivalent(for: habit, date: day.date) {
                underTarget += 1
            }
        }

        let adherence = evaluated == 0 ? 0 : (Double(underTarget) / Double(evaluated)) * 100
        return AdherenceResult(adherence: adherence, underTargetDays: underTarget, totalEvaluatedDays: evaluated)
    }

    func averagePerDay(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> Double {
        let daily = dailyTotals(for: habit, logs: logs, days: days, endingAt: endDate)
        guard !daily.isEmpty else { return 0 }
        return daily.reduce(0) { $0 + $1.total } / Double(daily.count)
    }

    func baselineAverage(for habit: Habit, logs: [LogEntry]) -> Double {
        guard habit.baselinePhaseDays > 0 else { return habit.baselineValue }
        let filtered = consumptionLogs(for: habit, from: logs)
        let baselineEnd = Calendar.current.date(byAddingDays: habit.baselinePhaseDays, to: habit.startDate.startOfDay)

        let baselineLogs = filtered.filter {
            $0.timestamp >= habit.startDate.startOfDay && $0.timestamp < baselineEnd
        }

        guard !baselineLogs.isEmpty else { return habit.baselineValue }
        let totalsByDay = Dictionary(grouping: baselineLogs) { $0.timestamp.startOfDay }
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
        return totalsByDay.values.reduce(0, +) / Double(max(1, totalsByDay.count))
    }

    func underTargetStreak(for habit: Habit, logs: [LogEntry], endingAt endDate: Date = .now) -> Int {
        let filtered = consumptionLogs(for: habit, from: logs)
        var streak = 0

        for offset in 0..<365 {
            let date = Calendar.current.date(byAddingDays: -offset, to: endDate.startOfDay)
            if isBaselineDay(for: habit, date: date) {
                continue
            }
            let total = filtered
                .filter { $0.timestamp.startOfDay == date }
                .reduce(0) { $0 + $1.amount }
            if total <= dailyTargetEquivalent(for: habit, date: date) {
                streak += 1
            } else {
                break
            }
        }

        return streak
    }

    func bestUnderTargetStreak(for habit: Habit, logs: [LogEntry]) -> Int {
        let filtered = consumptionLogs(for: habit, from: logs)
        let start = habit.startDate.startOfDay
        let today = Date().startOfDay
        let days = max(1, Calendar.current.dateComponents([.day], from: start, to: today).day ?? 0)

        var best = 0
        var current = 0

        for offset in 0...days {
            let date = Calendar.current.date(byAddingDays: offset, to: start)
            if isBaselineDay(for: habit, date: date) {
                continue
            }
            let total = filtered
                .filter { $0.timestamp.startOfDay == date }
                .reduce(0) { $0 + $1.amount }
            if total <= dailyTargetEquivalent(for: habit, date: date) {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }

        return best
    }

    func remainingAllowanceToday(for habit: Habit, logs: [LogEntry], now: Date = .now) -> Double {
        let filtered = consumptionLogs(for: habit, from: logs)
        let todayTotal = filtered
            .filter { $0.timestamp.startOfDay == now.startOfDay }
            .reduce(0) { $0 + $1.amount }
        return dailyTargetEquivalent(for: habit, date: now) - todayTotal
    }

    func progressToDailyTarget(for habit: Habit, logs: [LogEntry], now: Date = .now) -> Double {
        let filtered = consumptionLogs(for: habit, from: logs)
        let todayTotal = filtered
            .filter { $0.timestamp.startOfDay == now.startOfDay }
            .reduce(0) { $0 + $1.amount }
        let target = max(0.0001, dailyTargetEquivalent(for: habit, date: now))
        return min(todayTotal / target, 1)
    }

    func dailyTargetEquivalent(for habit: Habit, date: Date = .now) -> Double {
        if isBaselineDay(for: habit, date: date) {
            return max(0, habit.baselineValue)
        }

        if let plan = activePlan(for: habit),
           let step = step(for: plan, on: date) {
            return max(0, habit.measurementType.isWeekly ? step.targetValue / 7 : step.targetValue)
        }

        if habit.measurementType.isWeekly {
            return max(0, habit.targetValue / 7)
        }

        return max(0, habit.targetValue)
    }

    func weeklyTargetEquivalent(for habit: Habit, date: Date = .now) -> Double {
        if habit.measurementType.isWeekly {
            return max(0, habit.targetValue)
        }
        return max(0, habit.targetValue * 7)
    }

    func timeOfDayDistribution(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> [DistributionBucket] {
        let start = Calendar.current.date(byAddingDays: -(days - 1), to: endDate.startOfDay)
        let filtered = consumptionLogs(for: habit, from: logs).filter { $0.timestamp >= start }

        let grouped = Dictionary(grouping: filtered) { $0.timestamp.hourOfDay }
            .mapValues { Double($0.count) }

        return (0..<24).map { hour in
            DistributionBucket(label: "\(hour)", value: grouped[hour] ?? 0)
        }
    }

    func dayOfWeekDistribution(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> [DistributionBucket] {
        let start = Calendar.current.date(byAddingDays: -(days - 1), to: endDate.startOfDay)
        let filtered = consumptionLogs(for: habit, from: logs).filter { $0.timestamp >= start }

        let grouped = Dictionary(grouping: filtered) { $0.timestamp.dayOfWeekIndex }
            .mapValues { $0.reduce(0) { $0 + $1.amount } }

        return (1...7).map { weekday in
            DistributionBucket(label: weekday.shortWeekday, value: grouped[weekday] ?? 0)
        }
    }

    func topTriggers(for habit: Habit, logs: [LogEntry], limit: Int = 3) -> [(tag: String, count: Int)] {
        let filtered = self.logs(for: habit, from: logs)
        let tags = filtered.compactMap { $0.triggerTag?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let counts = Dictionary(grouping: tags, by: { $0 }).mapValues(\.count)

        return counts
            .sorted { lhs, rhs in
                if lhs.value == rhs.value { return lhs.key < rhs.key }
                return lhs.value > rhs.value
            }
            .prefix(limit)
            .map { ($0.key, $0.value) }
    }

    func moodSummary(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> MoodConsumptionSummary {
        let start = Calendar.current.date(byAddingDays: -(days - 1), to: endDate.startOfDay)
        let filtered = consumptionLogs(for: habit, from: logs).filter { $0.timestamp >= start && $0.moodScore != nil }

        let low = filtered.filter { ($0.moodScore ?? 0) <= 2 }.map(\.amount)
        let mid = filtered.filter { ($0.moodScore ?? 0) == 3 }.map(\.amount)
        let high = filtered.filter { ($0.moodScore ?? 0) >= 4 }.map(\.amount)

        let avgLow = low.isEmpty ? nil : low.reduce(0, +) / Double(low.count)
        let avgMid = mid.isEmpty ? nil : mid.reduce(0, +) / Double(mid.count)
        let avgHigh = high.isEmpty ? nil : high.reduce(0, +) / Double(high.count)

        let summary: String
        if let avgLow, let avgHigh {
            if avgLow > avgHigh {
                summary = "Lower-mood entries were usually linked to higher amounts."
            } else if avgHigh > avgLow {
                summary = "Higher-mood entries were usually linked to higher amounts."
            } else {
                summary = "Mood groups were similar in average amount."
            }
        } else {
            summary = "Not enough mood entries yet to spot a clear pattern."
        }

        return MoodConsumptionSummary(avgLowMood: avgLow, avgMidMood: avgMid, avgHighMood: avgHigh, summary: summary)
    }

    func volatility(for habit: Habit, logs: [LogEntry], days: Int, endingAt endDate: Date = .now) -> Double {
        let totals = dailyTotals(for: habit, logs: logs, days: days, endingAt: endDate).map(\.total)
        return totals.standardDeviation
    }

    func variabilityLabel(for stdDev: Double, dailyTarget: Double) -> String {
        let baseline = max(0.1, dailyTarget)
        let ratio = stdDev / baseline
        if ratio < 0.35 {
            return "Steady"
        }
        if ratio < 0.8 {
            return "Some swings"
        }
        return "Big swings"
    }

    private func consumptionLogs(for habit: Habit, from logs: [LogEntry]) -> [LogEntry] {
        logs.filter { $0.habit?.id == habit.id && $0.entryType == .consumption }
    }

    private func isBaselineDay(for habit: Habit, date: Date) -> Bool {
        guard habit.baselinePhaseDays > 0 else { return false }
        let day = date.startOfDay
        let start = habit.startDate.startOfDay
        guard day >= start else { return false }

        let offset = Calendar.current.dateComponents([.day], from: start, to: day).day ?? 0
        return offset < habit.baselinePhaseDays
    }

    private func activePlan(for habit: Habit) -> TaperPlan? {
        habit.taperPlans.first(where: { $0.active })
    }

    private func step(for plan: TaperPlan, on date: Date) -> TaperStep? {
        plan.steps
            .filter { $0.startDate.startOfDay <= date.startOfDay }
            .max(by: { $0.weekIndex < $1.weekIndex })
    }
}
