import Foundation
import UserNotifications

@MainActor
final class NotificationService: NotificationServiceProtocol {
    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    func scheduleDailyCheckIn(for habit: Habit, hour: Int, minute: Int) async {
        let identifier = notificationID(for: habit, type: .dailyCheckIn)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let content = UNMutableNotificationContent()
        content.title = "\(habit.name) check-in"
        content.body = "Add today's entry to keep your progress up to date."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
        } catch {
            assertionFailure("Failed to schedule check-in notification: \(error)")
        }
    }

    func schedulePredictedTrigger(for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>? = nil) async {
        let identifier = notificationID(for: habit, type: .predictedTrigger)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let hour = predictedTriggerHour(for: habit, logs: logs, quietHours: quietHours) ?? 16

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = 0

        let content = UNMutableNotificationContent()
        content.title = "\(habit.name) pattern reminder"
        content.body = "This is a common time from your recent logs. Try your plan for this moment."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
        } catch {
            assertionFailure("Failed to schedule predicted trigger notification: \(error)")
        }
    }

    func removeNotifications(for habit: Habit) {
        let ids = ReminderScheduleType.allCases.map { notificationID(for: habit, type: $0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func predictedTriggerHour(for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>?) -> Int? {
        let usageLogs = logs
            .filter { $0.habit?.id == habit.id && $0.entryType == .consumption }
            .suffix(80)

        guard !usageLogs.isEmpty else { return nil }

        let grouped = Dictionary(grouping: usageLogs) { Calendar.current.component(.hour, from: $0.timestamp) }
            .mapValues(\.count)

        let sorted = grouped.sorted { lhs, rhs in
            if lhs.value == rhs.value { return lhs.key < rhs.key }
            return lhs.value > rhs.value
        }

        for pair in sorted {
            if let quietHours, quietHours.contains(pair.key) {
                continue
            }
            return pair.key
        }

        return sorted.first?.key
    }

    private func notificationID(for habit: Habit, type: ReminderScheduleType) -> String {
        "habit.\(habit.id.uuidString).\(type.rawValue)"
    }
}
