import SwiftUI
import SwiftData

struct TaperPlanView: View {
    let habit: Habit
    @ObservedObject var viewModel: TaperPlanViewModel

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\TaperPlan.startDate, order: .reverse)]) private var allPlans: [TaperPlan]

    @State private var showingSavedBanner = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Step-down plan")
                            .font(.headline)
                        Text("Lower your goal a bit each week (10% to 25%). Adjust based on how you feel.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                controlsCard
                currentPlanCard
                timelineCard

                if showingSavedBanner {
                    Text("Saved.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.success)
                }

                CardContainer {
                    Text("Caffeine withdrawal notes in this app are general education only. Consult a professional if symptoms are severe or persistent.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Step-Down Plan")
        .onAppear {
            viewModel.seeded(from: activePlan)
        }
    }

    private var controlsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Plan setup")
                    .font(.headline)

                Text("Starting point: \(habit.baselineValue.formattedWithUnit(habit.displayUnit))")
                    .font(.subheadline)
                Text("Goal: \(habit.targetValue.formattedWithUnit(habit.displayUnit))")
                    .font(.subheadline)

                Picker("Speed", selection: $viewModel.pacePercent) {
                    Text("Slow").tag(10.0)
                    Text("Steady").tag(15.0)
                    Text("Fast").tag(20.0)
                    Text("Very fast").tag(25.0)
                }
                .pickerStyle(.segmented)

                Toggle("Use finish date", isOn: $viewModel.useTargetDate)
                if viewModel.useTargetDate {
                    DatePicker("Finish date", selection: $viewModel.targetDate, displayedComponents: .date)
                }

                Button("Save plan") {
                    _ = viewModel.savePlan(for: habit, in: modelContext)
                    showingSavedBanner = true
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
            }
        }
    }

    private var currentPlanCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("This week")
                    .font(.headline)

                if let activePlan {
                    let thisWeek = viewModel.thisWeekTarget(from: activePlan)
                    Text("Goal this week: \(thisWeek.formattedWithUnit(habit.displayUnit))")
                        .font(.subheadline)

                    if let nextDate = viewModel.nextReductionDate(from: activePlan) {
                        Text("Next change: \(DateFormatter.shortDate.string(from: nextDate))")
                            .font(.subheadline)
                    } else {
                        Text("Goal reached.")
                            .font(.subheadline)
                    }
                } else {
                    Text("No plan yet.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var timelineCard: some View {
        let steps = activePlan?.steps
            .sorted { $0.weekIndex < $1.weekIndex }
            .map {
                TaperStepDraft(weekIndex: $0.weekIndex, startDate: $0.startDate, targetValue: $0.targetValue)
            } ?? viewModel.previewSteps(for: habit)

        return CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("Plan timeline")
                    .font(.headline)

                ForEach(steps) { step in
                    HStack {
                        Text("Week \(step.weekIndex + 1)")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(step.startDate, style: .date)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Text(step.targetValue.formattedWithUnit(habit.displayUnit))
                        .font(.subheadline)
                    Divider()
                }
            }
        }
    }

    private var activePlan: TaperPlan? {
        allPlans.first(where: { $0.habit?.id == habit.id && $0.active })
    }
}
