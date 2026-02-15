import SwiftUI
import SwiftData

struct StatsView: View {
    @ObservedObject var viewModel: StatsViewModel

    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var logs: [LogEntry]
    @Query(sort: [SortDescriptor(\Insight.generatedAt, order: .reverse)]) private var insights: [Insight]
    @Query(sort: [SortDescriptor(\TaperPlan.startDate, order: .reverse)]) private var taperPlans: [TaperPlan]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Progress overview")
                            .font(.headline)
                        Text("All-time totals and recent trends. Variation shows how steady your pattern is.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)

                        Button("Share JSON") {
                            viewModel.exportAllData(
                                habits: habits,
                                logs: logs,
                                insights: insights,
                                taperPlans: taperPlans
                            )
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.accent)
                    }
                }

                ForEach(habits, id: \.id) { habit in
                    let snapshot = viewModel.snapshot(for: habit, logs: logs)
                    let isWeekly = habit.measurementType.isWeekly

                    CardContainer {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(habit.name, systemImage: habit.iconName)
                                .font(.headline)

                            row(label: "Total (all time)", value: snapshot.totalAllTime.formattedWithUnit(habit.displayUnit))
                            row(label: isWeekly ? "Average per week (12 weeks)" : "Average per day (30 days)", value: snapshot.average30d.formattedWithUnit(habit.displayUnit))
                            row(label: "Best week (12 weeks)", value: snapshot.bestWeek.formattedWithUnit(habit.displayUnit))
                            row(label: isWeekly ? "On-target weeks (12 weeks)" : "On-target days (30 days)", value: "\(snapshot.adherence30d.formattedValue(maxFractionDigits: 0))%")
                            row(label: isWeekly ? "Week-to-week variation" : "Day-to-day variation", value: snapshot.volatility.formattedValue())
                            row(label: "Consistency", value: snapshot.variabilityLabel)

                            Button("Share CSV") {
                                viewModel.exportCSV(for: habit, logs: logs)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                if habits.isEmpty {
                    EmptyStateView(
                        title: "No habits yet",
                        detail: "Create a habit to see progress and share your data.",
                        iconName: "chart.bar"
                    )
                }
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Progress")
        .sheet(item: Binding(
            get: { viewModel.shareURL.map(ShareableURL.init(url:)) },
            set: { _ in viewModel.shareURL = nil }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func row(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }
}

private struct ShareableURL: Identifiable {
    let id = UUID()
    let url: URL
}
