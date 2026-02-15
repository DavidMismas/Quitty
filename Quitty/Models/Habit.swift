import Foundation
import SwiftData

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    var presetType: PresetType
    var iconName: String
    var colorKey: String
    var measurementType: MeasurementType
    var baselineValue: Double
    var goalMode: GoalMode
    var targetValue: Double
    var startDate: Date
    var baselinePhaseDays: Int
    var active: Bool
    var createdAt: Date
    var updatedAt: Date
    var defaultQuickAddAmount: Double
    var notes: String?

    @Relationship(deleteRule: .cascade, inverse: \LogEntry.habit)
    var logs: [LogEntry]

    @Relationship(deleteRule: .cascade, inverse: \TaperPlan.habit)
    var taperPlans: [TaperPlan]

    @Relationship(deleteRule: .cascade, inverse: \Insight.habit)
    var insights: [Insight]

    @Relationship(deleteRule: .cascade, inverse: \Reminder.habit)
    var reminders: [Reminder]

    init(
        id: UUID = UUID(),
        name: String,
        presetType: PresetType,
        iconName: String,
        colorKey: String,
        measurementType: MeasurementType,
        baselineValue: Double,
        goalMode: GoalMode,
        targetValue: Double,
        startDate: Date,
        baselinePhaseDays: Int,
        active: Bool = true,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        defaultQuickAddAmount: Double,
        notes: String? = nil
    ) {
        self.id = id
        self.name = name
        self.presetType = presetType
        self.iconName = iconName
        self.colorKey = colorKey
        self.measurementType = measurementType
        self.baselineValue = baselineValue
        self.goalMode = goalMode
        self.targetValue = targetValue
        self.startDate = startDate
        self.baselinePhaseDays = baselinePhaseDays
        self.active = active
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.defaultQuickAddAmount = defaultQuickAddAmount
        self.notes = notes
        self.logs = []
        self.taperPlans = []
        self.insights = []
        self.reminders = []
    }

    var displayUnit: Unit {
        if measurementType.isDuration {
            return .minutes
        }
        if presetType == .coffee {
            return .cups
        }
        return .custom
    }

    var isInBaselinePhase: Bool {
        guard baselinePhaseDays > 0 else { return false }
        let daysElapsed = Calendar.current.dateComponents([.day], from: startDate.startOfDay, to: Date().startOfDay).day ?? 0
        return daysElapsed < baselinePhaseDays
    }
}
