import Foundation
import Combine
import SwiftData

@MainActor
final class TaperPlanViewModel: ObservableObject {
    @Published var pacePercent: Double = 15
    @Published var useTargetDate: Bool = false
    @Published var targetDate: Date = Calendar.current.date(byAddingDays: 42, to: .now)

    private let taperService: TaperServiceProtocol

    init(taperService: TaperServiceProtocol) {
        self.taperService = taperService
    }

    func seeded(from existingPlan: TaperPlan?) {
        guard let existingPlan else { return }
        pacePercent = existingPlan.pacePercentPerWeek
    }

    func previewSteps(for habit: Habit) -> [TaperStepDraft] {
        taperService.generateSteps(
            baseline: habit.baselineValue,
            target: habit.targetValue,
            pacePercentPerWeek: pacePercent,
            startDate: .now,
            targetDate: useTargetDate ? targetDate : nil
        )
    }

    func savePlan(for habit: Habit, in context: ModelContext) -> TaperPlan {
        taperService.applyPlan(
            to: habit,
            pacePercentPerWeek: pacePercent,
            startDate: .now,
            targetDate: useTargetDate ? targetDate : nil,
            in: context
        )
    }

    func thisWeekTarget(from plan: TaperPlan) -> Double {
        taperService.currentStep(for: plan, on: .now)?.targetValue ?? habitFallbackTarget(plan)
    }

    func nextReductionDate(from plan: TaperPlan) -> Date? {
        taperService.nextReductionDate(for: plan, on: .now)
    }

    private func habitFallbackTarget(_ plan: TaperPlan) -> Double {
        plan.habit?.targetValue ?? 0
    }
}
