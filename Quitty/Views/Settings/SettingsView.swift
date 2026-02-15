import SwiftUI
import SwiftData

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]
    @Query(sort: [SortDescriptor(\LogEntry.timestamp, order: .reverse)]) private var logs: [LogEntry]

    @State private var reminderHour: Int = 20
    @State private var reminderMinute: Int = 0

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
                Button("Turn on notifications") {
                    Task {
                        await viewModel.requestNotificationAuthorization()
                    }
                }

                Stepper("Reminder time: \(reminderHour):\(String(format: "%02d", reminderMinute))", value: $reminderHour, in: 0...23)

                ForEach(habits.filter(\.active), id: \.id) { habit in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(habit.name)
                            .font(.subheadline.weight(.semibold))

                        HStack {
                            Button("Daily reminder") {
                                Task {
                                    await viewModel.scheduleDailyCheckIn(for: habit, hour: reminderHour, minute: reminderMinute)
                                }
                            }
                            .buttonStyle(.bordered)

                            Button("Pattern reminder") {
                                Task {
                                    await viewModel.schedulePredictedReminder(for: habit, logs: logs, quietHours: nil)
                                }
                            }
                            .buttonStyle(.bordered)

                            Button("Turn off", role: .destructive) {
                                viewModel.removeNotifications(for: habit)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }

            Section("About") {
                Text("Each suggestion is tied to numbers from your own logs.")
                Text("Setbacks are treated as data, not failure.")
            }
        }
        .navigationTitle("Settings")
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Failed to save settings changes: \(error)")
        }
    }
}
