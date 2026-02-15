import SwiftUI
import SwiftData

struct HomeDashboardView: View {
    @ObservedObject var viewModel: HomeViewModel

    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var container: AppContainer

    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var logs: [LogEntry]

    @State private var showAddHabitFlow = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Track one day at a time")
                            .font(.headline)
                        Text("Tap Log now to capture what happened. You can add more details later.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)

                        Button {
                            showAddHabitFlow = true
                        } label: {
                            Label("Add Habit", systemImage: "plus.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if activeHabits.isEmpty {
                    EmptyStateView(
                        title: "No active habits",
                        detail: "Tap Add Habit to set one up in a simple flow.",
                        iconName: "tray"
                    )
                }

                ForEach(activeHabits, id: \.id) { habit in
                    let kpis = viewModel.kpis(for: habit, logs: logs)

                    NavigationLink {
                        HabitDetailView(
                            habit: habit,
                            viewModel: container.makeHabitDetailViewModel()
                        )
                    } label: {
                        HabitSummaryCardView(
                            habit: habit,
                            kpis: kpis,
                            hasActiveTimer: viewModel.hasActiveTimer(for: habit),
                            onQuickAdd: {
                                viewModel.quickAdd(habit: habit, in: modelContext)
                            },
                            onCustomLog: {
                                viewModel.customLogHabit = habit
                            },
                            onUrgeLog: {
                                viewModel.urgeLogHabit = habit
                            },
                            onStartTimer: {
                                viewModel.startTimer(for: habit)
                            },
                            onStopTimer: {
                                viewModel.stopTimer(for: habit, in: modelContext)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(20)
            .animation(.spring(response: 0.38, dampingFraction: 0.86), value: activeHabitIDs)
        }
        .background(AppTheme.background)
        .navigationTitle("Today")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddHabitFlow = true
                } label: {
                    Label("Add Habit", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddHabitFlow) {
            OnboardingFlowView(mode: .additionalHabit) {
                showAddHabitFlow = false
            }
        }
        .sheet(item: $viewModel.customLogHabit) { habit in
            LogEntryEditorSheet(
                title: "Add Entry",
                unit: habit.displayUnit,
                includeAmount: true,
                initialAmount: habit.defaultQuickAddAmount,
                initialTimestamp: .now
            ) { amount, timestamp, triggerTag, moodScore, note in
                viewModel.addCustom(
                    habit: habit,
                    amount: amount,
                    timestamp: timestamp,
                    triggerTag: triggerTag,
                    moodScore: moodScore,
                    note: note,
                    in: modelContext
                )
            }
        }
        .sheet(item: $viewModel.urgeLogHabit) { habit in
            LogEntryEditorSheet(
                title: "Log Craving",
                unit: habit.displayUnit,
                includeAmount: false,
                initialAmount: 0,
                initialTimestamp: .now
            ) { _, timestamp, triggerTag, moodScore, note in
                viewModel.addUrge(
                    habit: habit,
                    timestamp: timestamp,
                    triggerTag: triggerTag,
                    moodScore: moodScore,
                    note: note,
                    in: modelContext
                )
            }
        }
    }

    private var activeHabits: [Habit] {
        habits.filter(\.active)
    }

    private var activeHabitIDs: [UUID] {
        activeHabits.map(\.id)
    }
}
