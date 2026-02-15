import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var notificationsAuthorized: Bool = false

    private let notificationService: NotificationServiceProtocol

    init(notificationService: NotificationServiceProtocol) {
        self.notificationService = notificationService
    }

    func requestNotificationAuthorization() async {
        notificationsAuthorized = await notificationService.requestAuthorization()
    }

    func scheduleDailyCheckIn(for habit: Habit, hour: Int, minute: Int) async {
        await notificationService.scheduleDailyCheckIn(for: habit, hour: hour, minute: minute)
    }

    func schedulePredictedReminder(for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>?) async {
        await notificationService.schedulePredictedTrigger(for: habit, logs: logs, quietHours: quietHours)
    }

    func removeNotifications(for habit: Habit) {
        notificationService.removeNotifications(for: habit)
    }
}
