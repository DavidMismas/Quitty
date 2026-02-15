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

    func notificationsEnabled() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    func scheduleDailyCheckIn(for habit: Habit, hour: Int, minute: Int) async -> Bool {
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
            return true
        } catch {
            assertionFailure("Failed to schedule check-in notification: \(error)")
            return false
        }
    }

    func schedulePredictedTrigger(for habit: Habit, logs: [LogEntry], quietHours: ClosedRange<Int>? = nil) async -> Bool {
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
            return true
        } catch {
            assertionFailure("Failed to schedule predicted trigger notification: \(error)")
            return false
        }
    }

    func removeNotifications(for habit: Habit) {
        let ids = ReminderScheduleType.allCases.map { notificationID(for: habit, type: $0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func removeNotification(for habit: Habit, type: ReminderScheduleType) {
        center.removePendingNotificationRequests(withIdentifiers: [notificationID(for: habit, type: type)])
    }

    func reminderStatus(for habits: [Habit]) async -> [UUID: HabitReminderStatus] {
        let requests = await center.pendingNotificationRequests()
        var statusByHabit = Dictionary(uniqueKeysWithValues: habits.map { ($0.id, HabitReminderStatus.empty) })

        for request in requests {
            let parts = request.identifier.split(separator: ".")
            guard parts.count == 3,
                  parts[0] == "habit",
                  let habitID = UUID(uuidString: String(parts[1])),
                  let scheduleType = ReminderScheduleType(rawValue: String(parts[2])),
                  var status = statusByHabit[habitID] else {
                continue
            }

            let trigger = request.trigger as? UNCalendarNotificationTrigger
            let hour = trigger?.dateComponents.hour
            let minute = trigger?.dateComponents.minute

            switch scheduleType {
            case .dailyCheckIn:
                status.dailyEnabled = true
                status.dailyHour = hour
                status.dailyMinute = minute
            case .predictedTrigger:
                status.patternEnabled = true
                status.patternHour = hour
                status.patternMinute = minute
            }

            statusByHabit[habitID] = status
        }

        return statusByHabit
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
