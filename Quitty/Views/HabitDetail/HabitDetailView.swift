import SwiftUI
import SwiftData
import Charts

struct HabitDetailView: View {
    let habit: Habit
    @ObservedObject var viewModel: HabitDetailViewModel

    @EnvironmentObject private var container: AppContainer
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var allLogs: [LogEntry]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                kpiHeaderCard

                if habit.presetType == .coffee {
                    NavigationLink {
                        TaperPlanView(habit: habit, viewModel: container.makeTaperPlanViewModel())
                    } label: {
                        CardContainer {
                            Label("Open Step-Down Plan", systemImage: "calendar.badge.clock")
                                .font(.headline)
                                .foregroundStyle(AppTheme.accent)
                        }
                    }
                    .buttonStyle(.plain)
                }

                dailyChartCard
                weeklyChartCard
                timeOfDayCard
                dayOfWeekCard
                tagsAnalysisCard
                logsCard
                disclaimerCard
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $viewModel.editingEntry) { entry in
            LogEntryEditorSheet(
                title: "Edit Entry",
                unit: entry.unit,
                includeAmount: entry.entryType == .consumption,
                initialAmount: entry.amount,
                initialTimestamp: entry.timestamp,
                initialTriggerTag: entry.triggerTag ?? "",
                initialMood: entry.moodScore ?? 3,
                initialNote: entry.note ?? ""
            ) { amount, timestamp, triggerTag, moodScore, note in
                viewModel.update(
                    entry: entry,
                    amount: amount,
                    timestamp: timestamp,
                    triggerTag: triggerTag,
                    moodScore: moodScore,
                    note: note,
                    in: modelContext
                )
            }
        }
    }

    private var habitLogs: [LogEntry] {
        allLogs.filter { $0.habit?.id == habit.id }
    }

    private var kpiHeaderCard: some View {
        let kpis = viewModel.kpis(for: habit, logs: allLogs)

        return CardContainer {
            VStack(alignment: .leading, spacing: 14) {
                Text("Progress snapshot")
                    .font(.headline)

                HStack(spacing: 16) {
                    statBlock(
                        title: "Starting average",
                        value: kpis.baselineAverage.formattedWithUnit(habit.displayUnit)
                    )
                    statBlock(
                        title: "Last 7-day average",
                        value: kpis.currentAverage7d.formattedWithUnit(habit.displayUnit)
                    )
                }

                Picker("Time range", selection: $viewModel.selectedWindow) {
                    ForEach(HabitDetailViewModel.TimeWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 16) {
                    statBlock(
                        title: "On-target days",
                        value: "\(kpis.adherencePercent.formattedValue(maxFractionDigits: 0))%"
                    )
                    statBlock(
                        title: "Current run",
                        value: "\(kpis.underTargetStreak)d"
                    )
                    statBlock(
                        title: "Best run",
                        value: "\(kpis.bestStreak)d"
                    )
                }
            }
        }
    }

    private var dailyChartCard: some View {
        let daily = viewModel.dailySeries(for: habit, logs: allLogs)
        let goalLine = viewModel.dailyTarget(for: habit)

        return CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Daily trend (30 days)")
                    .font(.headline)

                Chart {
                    ForEach(daily) { point in
                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Daily Total", point.total)
                        )
                        .foregroundStyle(AppTheme.accent)
                    }

                    ForEach(daily) { point in
                        if let moving = point.movingAverage {
                            LineMark(
                                x: .value("Date", point.date),
                                y: .value("7-day Average", moving)
                            )
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 3]))
                            .foregroundStyle(AppTheme.success)
                        }
                    }

                    RuleMark(y: .value("Goal", goalLine))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [6]))
                        .foregroundStyle(AppTheme.warning)
                }
                .frame(height: 220)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .accessibilityLabel("Daily trend chart with goal and seven day average")
            }
        }
    }

    private var weeklyChartCard: some View {
        let weekly = viewModel.weeklySeries(for: habit, logs: allLogs)
        let weeklyGoal = viewModel.weeklyTarget(for: habit)

        return CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Weekly totals (12 weeks)")
                    .font(.headline)

                Chart {
                    ForEach(weekly) { point in
                        BarMark(
                            x: .value("Week", point.weekStart, unit: .weekOfYear),
                            y: .value("Total", point.total)
                        )
                        .foregroundStyle(AppTheme.accent.opacity(0.75))
                    }

                    RuleMark(y: .value("Goal", weeklyGoal))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [6]))
                        .foregroundStyle(AppTheme.warning)
                }
                .frame(height: 210)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .accessibilityLabel("Weekly totals chart with goal line")
            }
        }
    }

    private var timeOfDayCard: some View {
        let buckets = viewModel.timeDistribution(for: habit, logs: allLogs)

        return CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Times of day")
                    .font(.headline)

                Chart(Array(buckets.enumerated()), id: \.offset) { index, bucket in
                    BarMark(
                        x: .value("Hour", index),
                        y: .value("Count", bucket.value)
                    )
                    .foregroundStyle(AppTheme.accent.opacity(0.7))
                }
                .frame(height: 190)
                .chartXAxis {
                    AxisMarks(values: [0, 6, 12, 18, 23]) {
                        AxisValueLabel()
                    }
                }
                .accessibilityLabel("Chart of logged entries by hour")
            }
        }
    }

    private var dayOfWeekCard: some View {
        let buckets = viewModel.weekdayDistribution(for: habit, logs: allLogs)

        return CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Days of week")
                    .font(.headline)

                Chart(buckets) { bucket in
                    BarMark(
                        x: .value("Weekday", bucket.label),
                        y: .value("Total", bucket.value)
                    )
                    .foregroundStyle(AppTheme.success.opacity(0.8))
                }
                .frame(height: 190)
                .accessibilityLabel("Chart of totals by day of week")
            }
        }
    }

    private var tagsAnalysisCard: some View {
        let topTags = viewModel.topTriggers(for: habit, logs: allLogs)
        let mood = viewModel.moodSummary(for: habit, logs: allLogs)

        return CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("Triggers and mood")
                    .font(.headline)

                Text("Common triggers")
                    .font(.subheadline.weight(.semibold))

                if topTags.isEmpty {
                    Text("No triggers logged yet.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(Array(topTags.enumerated()), id: \.offset) { _, item in
                        Text("- \(item.tag): \(item.count) times")
                            .font(.subheadline)
                    }
                }

                Divider()

                Text("Mood and amount")
                    .font(.subheadline.weight(.semibold))
                Text(mood.summary)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("Pattern only. This does not prove cause.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
    }

    private var logsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("History")
                    .font(.headline)

                if habitLogs.isEmpty {
                    Text("No logs yet.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                ForEach(habitLogs.prefix(50), id: \.id) { entry in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.entryType == .urge ? "Craving" : entry.amount.formattedWithUnit(entry.unit))
                                .font(.subheadline.weight(.semibold))
                            Text(DateFormatter.shortDateTime.string(from: entry.timestamp))
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            if let tag = entry.triggerTag {
                                Text("Trigger: \(tag)")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }

                        Spacer()

                        Button {
                            viewModel.editingEntry = entry
                        } label: {
                            Image(systemName: "pencil")
                        }
                        .buttonStyle(.borderless)

                        Button(role: .destructive) {
                            viewModel.delete(entry: entry, in: modelContext)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }

                    Divider()
                }
            }
        }
    }

    private var disclaimerCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 6) {
                Text("Note")
                    .font(.headline)
                Text("Insights come from your own logs and clear calculations. Use them as ideas to test, not medical advice.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func statBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
