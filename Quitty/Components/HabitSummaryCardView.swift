import SwiftUI

struct HabitSummaryCardView: View {
    let habit: Habit
    let kpis: HabitKPIs
    let hasActiveTimer: Bool
    let onQuickAdd: () -> Void
    let onCustomLog: () -> Void
    let onUrgeLog: () -> Void
    let onStartTimer: () -> Void
    let onStopTimer: () -> Void

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    Label(habit.name, systemImage: habit.iconName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(AppTheme.color(for: habit.colorKey))
                    Spacer()
                    if habit.isInBaselinePhase {
                        Text("Watch")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.warning.opacity(0.2))
                            .clipShape(Capsule())
                    }
                }

                KPIStripView(
                    adherence: kpis.adherence7d,
                    average: kpis.average7d,
                    streak: kpis.underTargetStreak,
                    unit: habit.displayUnit
                )

                TargetProgressView(progress: kpis.todayProgress, remaining: kpis.remainingToday, unit: habit.displayUnit)

                QuickLogCardView(
                    quickAddLabel: "+\(habit.defaultQuickAddAmount.formattedWithUnit(habit.displayUnit))",
                    isDurationHabit: habit.measurementType.isDuration,
                    hasActiveTimer: hasActiveTimer,
                    onQuickAdd: onQuickAdd,
                    onCustom: onCustomLog,
                    onUrge: onUrgeLog,
                    onStartTimer: onStartTimer,
                    onStopTimer: onStopTimer
                )
            }
        }
    }
}
