import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var notificationsAuthorized: Bool = false
    @Published var reminderStatuses: [UUID: HabitReminderStatus] = [:]
    @Published var lastReminderMessage: String?

    private let notificationService: NotificationServiceProtocol

    init(notificationService: NotificationServiceProtocol) {
        self.notificationService = notificationService
    }

    func requestNotificationAuthorization() async {
        notificationsAuthorized = await notificationService.requestAuthorization()
        lastReminderMessage = notificationsAuthorized ? "System notifications are ON." : "System notifications are OFF."
    }

    func setDailyReminder(_ enabled: Bool, for habit: Habit, hour: Int, minute: Int) async {
        if enabled {
            let success = await notificationService.scheduleDailyCheckIn(for: habit, hour: hour, minute: minute)
            if success {
                lastReminderMessage = "Daily reminder ON for \(habit.name) at \(timeLabel(hour: hour, minute: minute))."
            } else {
                lastReminderMessage = "Could not turn ON daily reminder for \(habit.name)."
            }
            return
        }

        notificationService.removeNotification(for: habit, type: .dailyCheckIn)
        lastReminderMessage = "Daily reminder OFF for \(habit.name)."
    }

    func setPatternReminder(_ enabled: Bool, for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>?) async {
        if enabled {
            let success = await notificationService.schedulePredictedTrigger(for: habit, logs: logs, quietHours: quietHours)
            if success {
                lastReminderMessage = "Pattern reminder ON for \(habit.name)."
            } else {
                lastReminderMessage = "Could not turn ON pattern reminder for \(habit.name)."
            }
            return
        }

        notificationService.removeNotification(for: habit, type: .predictedTrigger)
        lastReminderMessage = "Pattern reminder OFF for \(habit.name)."
    }

    func removeNotifications(for habit: Habit) {
        notificationService.removeNotifications(for: habit)
        lastReminderMessage = "All reminders OFF for \(habit.name)."
    }

    func refreshReminderState(for habits: [Habit]) async {
        notificationsAuthorized = await notificationService.notificationsEnabled()
        reminderStatuses = await notificationService.reminderStatus(for: habits)
    }

    func status(for habit: Habit) -> HabitReminderStatus {
        reminderStatuses[habit.id] ?? .empty
    }

    private func timeLabel(hour: Int, minute: Int) -> String {
        String(format: "%02d:%02d", hour, minute)
    }
}
