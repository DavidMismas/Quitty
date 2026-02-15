import SwiftUI
import SwiftData

struct InsightsView: View {
    @ObservedObject var viewModel: InsightsViewModel

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var logs: [LogEntry]
    @Query(sort: [SortDescriptor(\Insight.generatedAt, order: .reverse)]) private var insights: [Insight]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Weekly check-in")
                            .font(.headline)
                        Text("Private, on-device summaries with clear findings and small next steps.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                ForEach(activeHabits, id: \.id) { habit in
                    CardContainer {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label(habit.name, systemImage: habit.iconName)
                                    .font(.headline)
                                Spacer()
                                Button {
                                    Task {
                                        await viewModel.generateReport(for: habit, logs: logs, in: modelContext)
                                    }
                                } label: {
                                    if viewModel.isGenerating(for: habit) {
                                        ProgressView()
                                    } else {
                                        Text("Generate this week")
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppTheme.accent)
                                .disabled(viewModel.isGenerating(for: habit))
                            }

                            if let latest = latestInsight(for: habit) {
                                InsightCardView(insight: latest)
                            } else {
                                Text("No report yet. Generate one to see what your recent data shows.")
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                    }
                }

                if activeHabits.isEmpty {
                    EmptyStateView(
                        title: "No active habits",
                        detail: "Check-ins appear after you add a habit and start logging.",
                        iconName: "lightbulb"
                    )
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Insights")
    }

    private var activeHabits: [Habit] {
        habits.filter(\.active)
    }

    private func latestInsight(for habit: Habit) -> Insight? {
        insights.first(where: { $0.habit?.id == habit.id })
    }
}
