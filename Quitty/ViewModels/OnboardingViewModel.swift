import Foundation
import Combine
import SwiftData

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var selectedPreset: PresetType = .coffee {
        didSet {
            if selectedPreset != .custom {
                customName = ""
            }

            // Social media is usually better tracked as time.
            if selectedPreset == .socialMedia && !measurementType.isDuration {
                measurementType = measurementType.isWeekly ? .durationPerWeek : .durationPerDay
            }

            // Coffee is usually tracked as count.
            if selectedPreset == .coffee && measurementType.isDuration {
                measurementType = measurementType.isWeekly ? .countPerWeek : .countPerDay
            }

            // Custom keeps only the simple options: times/day, times/week, or hours/day.
            if selectedPreset == .custom && measurementType == .durationPerWeek {
                measurementType = .durationPerDay
            }

            if goalMode == .reduce {
                targetValue = suggestedReductionTarget(from: baselineValue)
            }
        }
    }

    @Published var customName: String = ""

    @Published var measurementType: MeasurementType = .countPerDay {
        didSet {
            quickAddAmount = recommendedQuickAdd
            if goalMode == .reduce {
                targetValue = suggestedReductionTarget(from: baselineValue)
            }
        }
    }

    @Published var baselineValue: Double = 3 {
        didSet {
            if goalMode == .reduce {
                targetValue = suggestedReductionTarget(from: baselineValue)
            }
        }
    }

    @Published var goalMode: GoalMode = .reduce {
        didSet {
            if goalMode == .quit {
                targetValue = 0
            } else {
                targetValue = suggestedReductionTarget(from: baselineValue)
            }
        }
    }

    @Published var targetValue: Double = 2

    @Published var baselinePhaseEnabled: Bool = true
    @Published var baselinePhaseDays: Int = 7
    @Published var quickAddAmount: Double = 1
    @Published var notes: String = ""

    @Published var taperEnabled: Bool = true
    @Published var taperPace: Double = 15
    @Published var taperTargetDateEnabled: Bool = false
    @Published var taperTargetDate: Date = Calendar.current.date(byAddingDays: 42, to: .now)

    var resolvedName: String {
        if selectedPreset == .custom {
            return customName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return selectedPreset.title
    }

    var canCreateHabit: Bool {
        !resolvedName.isEmpty && baselineValue >= 0 && effectiveTarget >= 0 && quickAddAmount > 0
    }

    var showTaperOptions: Bool {
        selectedPreset == .coffee
    }

    var effectiveTarget: Double {
        goalMode == .quit ? 0 : targetValue
    }

    var recommendedQuickAdd: Double {
        measurementType.isDuration ? 15 : 1
    }

    var usesWholeNumberSteps: Bool {
        !measurementType.isDuration
    }

    var stepSize: Double {
        usesWholeNumberSteps ? 1 : 5
    }

    var amountRange: ClosedRange<Double> {
        if measurementType.isDuration {
            return measurementType.isWeekly ? 0...5000 : 0...600
        }
        return measurementType.isWeekly ? 0...100 : 0...30
    }

    var quickAddHint: String {
        measurementType.isDuration ? "Quick add suggests 15 min." : "Quick add suggests 1 unit."
    }

    var goalModeTitle: String {
        goalMode == .reduce ? "Cut down" : "Stop"
    }

    func createHabit(in context: ModelContext, taperService: TaperServiceProtocol) -> Habit? {
        guard canCreateHabit else { return nil }

        let habit = Habit(
            name: resolvedName,
            presetType: selectedPreset,
            iconName: selectedPreset.iconName,
            colorKey: selectedPreset.semanticColorKey,
            measurementType: measurementType,
            baselineValue: normalized(baselineValue),
            goalMode: goalMode,
            targetValue: normalized(effectiveTarget),
            startDate: .now,
            baselinePhaseDays: baselinePhaseEnabled ? baselinePhaseDays : 0,
            defaultQuickAddAmount: normalized(quickAddAmount),
            notes: notes.nilIfEmpty
        )

        context.insert(habit)

        if showTaperOptions && taperEnabled {
            _ = taperService.applyPlan(
                to: habit,
                pacePercentPerWeek: taperPace,
                startDate: .now,
                targetDate: taperTargetDateEnabled ? taperTargetDate : nil,
                in: context
            )
        }

        do {
            try context.save()
            return habit
        } catch {
            assertionFailure("Failed to create habit: \(error)")
            return nil
        }
    }

    private func suggestedReductionTarget(from baseline: Double) -> Double {
        guard baseline > 0 else { return 0 }

        if usesWholeNumberSteps {
            let next = max(0, baseline.rounded(.down) - 1)
            return next
        }

        let raw = max(0, baseline * 0.75)
        return (raw / 5).rounded() * 5
    }

    private func normalized(_ value: Double) -> Double {
        if usesWholeNumberSteps {
            return value.rounded()
        }
        return (value / 5).rounded() * 5
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
