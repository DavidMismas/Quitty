import Foundation
import SwiftData

@Model
final class TaperPlan {
    @Attribute(.unique) var id: UUID
    @Relationship var habit: Habit?
    var startDate: Date
    var pacePercentPerWeek: Double
    var active: Bool

    @Relationship(deleteRule: .cascade, inverse: \TaperStep.plan)
    var steps: [TaperStep]

    init(
        id: UUID = UUID(),
        habit: Habit,
        startDate: Date,
        pacePercentPerWeek: Double,
        active: Bool = true,
        steps: [TaperStep] = []
    ) {
        self.id = id
        self.habit = habit
        self.startDate = startDate
        self.pacePercentPerWeek = pacePercentPerWeek
        self.active = active
        self.steps = steps
    }
}

@Model
final class TaperStep {
    @Attribute(.unique) var id: UUID
    @Relationship var plan: TaperPlan?
    var weekIndex: Int
    var startDate: Date
    var targetValue: Double

    init(
        id: UUID = UUID(),
        plan: TaperPlan? = nil,
        weekIndex: Int,
        startDate: Date,
        targetValue: Double
    ) {
        self.id = id
        self.plan = plan
        self.weekIndex = weekIndex
        self.startDate = startDate
        self.targetValue = targetValue
    }
}
