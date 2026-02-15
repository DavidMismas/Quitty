import Foundation
import SwiftData

final class TaperService: TaperServiceProtocol {
    func generateSteps(
        baseline: Double,
        target: Double,
        pacePercentPerWeek: Double,
        startDate: Date,
        targetDate: Date? = nil
    ) -> [TaperStepDraft] {
        let safeBaseline = max(0, baseline)
        let safeTarget = max(0, target)
        let pace = max(0.01, min(0.90, pacePercentPerWeek / 100))

        guard safeBaseline > safeTarget else {
            return [TaperStepDraft(weekIndex: 0, startDate: startDate.startOfDay, targetValue: safeTarget)]
        }

        var generated = generatePacedSteps(
            baseline: safeBaseline,
            target: safeTarget,
            pace: pace,
            startDate: startDate.startOfDay
        )

        if let targetDate {
            let weeksAvailable = max(1, Calendar.current.dateComponents([.weekOfYear], from: startDate.startOfDay, to: targetDate.startOfDay).weekOfYear ?? 1)

            if generated.count - 1 > weeksAvailable {
                generated = generateLinearSteps(
                    baseline: safeBaseline,
                    target: safeTarget,
                    weeks: weeksAvailable,
                    startDate: startDate.startOfDay
                )
            }
        }

        return generated
    }

    @MainActor
    func applyPlan(
        to habit: Habit,
        pacePercentPerWeek: Double,
        startDate: Date,
        targetDate: Date?,
        in context: ModelContext
    ) -> TaperPlan {
        for existing in habit.taperPlans {
            existing.active = false
        }

        let drafts = generateSteps(
            baseline: habit.baselineValue,
            target: habit.targetValue,
            pacePercentPerWeek: pacePercentPerWeek,
            startDate: startDate,
            targetDate: targetDate
        )

        let plan = TaperPlan(
            habit: habit,
            startDate: startDate.startOfDay,
            pacePercentPerWeek: pacePercentPerWeek,
            active: true
        )
        context.insert(plan)

        for draft in drafts {
            let step = TaperStep(
                plan: plan,
                weekIndex: draft.weekIndex,
                startDate: draft.startDate,
                targetValue: draft.targetValue
            )
            context.insert(step)
            plan.steps.append(step)
        }

        habit.updatedAt = .now

        do {
            try context.save()
        } catch {
            assertionFailure("Failed to save taper plan: \(error)")
        }

        return plan
    }

    func currentStep(for plan: TaperPlan, on date: Date = .now) -> TaperStep? {
        plan.steps
            .filter { $0.startDate.startOfDay <= date.startOfDay }
            .max(by: { $0.weekIndex < $1.weekIndex })
    }

    func nextReductionDate(for plan: TaperPlan, on date: Date = .now) -> Date? {
        plan.steps
            .filter { $0.startDate.startOfDay > date.startOfDay }
            .min(by: { $0.startDate < $1.startDate })?
            .startDate
    }

    private func generatePacedSteps(
        baseline: Double,
        target: Double,
        pace: Double,
        startDate: Date
    ) -> [TaperStepDraft] {
        var steps: [TaperStepDraft] = [
            TaperStepDraft(weekIndex: 0, startDate: startDate, targetValue: baseline)
        ]

        var current = baseline
        var week = 1

        while current > target {
            let reduced = max(target, current * (1 - pace))
            let rounded = roundedTarget(reduced)
            let stepDate = Calendar.current.date(byAddingWeeks: week, to: startDate)
            steps.append(TaperStepDraft(weekIndex: week, startDate: stepDate, targetValue: rounded))

            if abs(rounded - target) < 0.001 {
                break
            }

            current = rounded
            week += 1

            if week > 52 {
                break
            }
        }

        if steps.last?.targetValue != target {
            let stepDate = Calendar.current.date(byAddingWeeks: week, to: startDate)
            steps.append(TaperStepDraft(weekIndex: week, startDate: stepDate, targetValue: target))
        }

        return steps
    }

    private func generateLinearSteps(
        baseline: Double,
        target: Double,
        weeks: Int,
        startDate: Date
    ) -> [TaperStepDraft] {
        let delta = (baseline - target) / Double(weeks)

        return (0...weeks).map { week in
            let value = max(target, baseline - delta * Double(week))
            return TaperStepDraft(
                weekIndex: week,
                startDate: Calendar.current.date(byAddingWeeks: week, to: startDate),
                targetValue: roundedTarget(value)
            )
        }
    }

    private func roundedTarget(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}
