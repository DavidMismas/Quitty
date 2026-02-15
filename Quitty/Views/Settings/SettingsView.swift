import SwiftUI
import SwiftData

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var logs: [LogEntry]

    @State private var defaultReminderTime: Date = SettingsView.makeTime(hour: 20, minute: 0)

    var body: some View {
        Form {
            Section("Your data") {
                Text("Your data stays on this device unless you choose to share an export.")
                Text("TaperLab helps you track habits and try small changes. It is not a medical device.")
                Text("For caffeine withdrawal concerns, consult a professional if needed.")
            }

            Section("Habits") {
                ForEach(habits, id: \.id) { habit in
                    Toggle(habit.name, isOn: Binding(
                        get: { habit.active },
                        set: { newValue in
                            habit.active = newValue
                            habit.updatedAt = .now
                            saveContext()
                        }
                    ))
                }
            }

            Section("Reminders") {
                Text("Reminders are per habit. Daily is a fixed time. Pattern uses your recent logs.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)

                HStack {
                    Text("System notifications")
                    Spacer()
                    statusBadge(
                        text: viewModel.notificationsAuthorized ? "ON" : "OFF",
                        color: viewModel.notificationsAuthorized ? AppTheme.success : AppTheme.textTertiary
                    )
                }

                Button("Turn on system notifications") {
                    Task {
                        await viewModel.requestNotificationAuthorization()
                        await viewModel.refreshReminderState(for: activeHabits)
                    }
                }
                .buttonStyle(.bordered)

                HStack {
                    Text("Default daily time")
                    Spacer()
                    DatePicker(
                        "",
                        selection: $defaultReminderTime,
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                }

                ForEach(activeHabits, id: \.id) { habit in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(habit.name)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            statusBadge(
                                text: reminderEnabled(for: habit) ? "ON" : "OFF",
                                color: reminderEnabled(for: habit) ? AppTheme.success : AppTheme.textTertiary
                            )
                        }

                        Toggle(isOn: Binding(
                            get: { viewModel.status(for: habit).dailyEnabled },
                            set: { enabled in
                                Task {
                                    let time = dailyTime(for: habit)
                                    await viewModel.setDailyReminder(enabled, for: habit, hour: time.hour, minute: time.minute)
                                    await viewModel.refreshReminderState(for: activeHabits)
                                }
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Daily check-in")
                                Text(dailySummary(for: habit))
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }

                        if viewModel.status(for: habit).dailyEnabled {
                            HStack {
                                Text("Daily time")
                                    .foregroundStyle(AppTheme.textSecondary)
                                Spacer()
                                DatePicker(
                                    "",
                                    selection: dailyTimeBinding(for: habit),
                                    displayedComponents: .hourAndMinute
                                )
                                .labelsHidden()
                            }
                        }

                        Toggle(isOn: Binding(
                            get: { viewModel.status(for: habit).patternEnabled },
                            set: { enabled in
                                Task {
                                    await viewModel.setPatternReminder(enabled, for: habit, logs: logs, quietHours: nil)
                                    await viewModel.refreshReminderState(for: activeHabits)
                                }
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Smart pattern reminder")
                                Text(patternSummary(for: habit))
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }

                        if reminderEnabled(for: habit) {
                            Button("Turn all off", role: .destructive) {
                                viewModel.removeNotifications(for: habit)
                                Task { await viewModel.refreshReminderState(for: activeHabits) }
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(.vertical, 6)
                }

                if activeHabits.isEmpty {
                    Text("Add a habit to set reminders.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                if let message = viewModel.lastReminderMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Section("About") {
                Text("Each suggestion is tied to numbers from your own logs.")
                Text("Setbacks are treated as data, not failure.")
            }
        }
        .navigationTitle("Settings")
        .task {
            await viewModel.refreshReminderState(for: activeHabits)
        }
        .onChange(of: activeHabitIDs) { _, _ in
            Task {
                await viewModel.refreshReminderState(for: activeHabits)
            }
        }
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Failed to save settings changes: \(error)")
        }
    }

    private var activeHabits: [Habit] {
        habits.filter(\.active)
    }

    private var activeHabitIDs: [UUID] {
        activeHabits.map(\.id)
    }

    private func reminderEnabled(for habit: Habit) -> Bool {
        let status = viewModel.status(for: habit)
        return status.dailyEnabled || status.patternEnabled
    }

    private func dailySummary(for habit: Habit) -> String {
        let status = viewModel.status(for: habit)
        guard status.dailyEnabled else { return "Off" }
        return "Every day at \(formattedTime(hour: dailyTime(for: habit).hour, minute: dailyTime(for: habit).minute))"
    }

    private func patternSummary(for habit: Habit) -> String {
        let status = viewModel.status(for: habit)
        guard status.patternEnabled else { return "Off" }

        if let hour = status.patternHour {
            let minute = status.patternMinute ?? 0
            return "Usually around \(formattedTime(hour: hour, minute: minute))"
        }

        return "On (based on recent entries)"
    }

    private func dailyTimeBinding(for habit: Habit) -> Binding<Date> {
        Binding(
            get: {
                let time = dailyTime(for: habit)
                return Self.makeTime(hour: time.hour, minute: time.minute)
            },
            set: { newDate in
                let time = hourMinute(from: newDate)
                Task {
                    await viewModel.setDailyReminder(true, for: habit, hour: time.hour, minute: time.minute)
                    await viewModel.refreshReminderState(for: activeHabits)
                }
            }
        )
    }

    private func dailyTime(for habit: Habit) -> (hour: Int, minute: Int) {
        let status = viewModel.status(for: habit)
        if let hour = status.dailyHour {
            return (hour, status.dailyMinute ?? 0)
        }
        return hourMinute(from: defaultReminderTime)
    }

    private func hourMinute(from date: Date) -> (hour: Int, minute: Int) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 20, components.minute ?? 0)
    }

    private static func makeTime(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? .now
    }

    private func formattedTime(hour: Int, minute: Int) -> String {
        String(format: "%02d:%02d", hour, minute)
    }

    private func statusBadge(text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}
