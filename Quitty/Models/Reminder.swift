import Foundation
import SwiftData

@Model
final class Reminder {
    @Attribute(.unique) var id: UUID
    @Relationship var habit: Habit?
    var scheduleType: ReminderScheduleType
    var hour: Int
    var minute: Int
    var weekdaysMask: Int
    var enabled: Bool
    var quietHoursStart: Int?
    var quietHoursEnd: Int?

    init(
        id: UUID = UUID(),
        habit: Habit,
        scheduleType: ReminderScheduleType,
        hour: Int,
        minute: Int,
        weekdaysMask: Int = 0b1111111,
        enabled: Bool = true,
        quietHoursStart: Int? = nil,
        quietHoursEnd: Int? = nil
    ) {
        self.id = id
        self.habit = habit
        self.scheduleType = scheduleType
        self.hour = hour
        self.minute = minute
        self.weekdaysMask = weekdaysMask
        self.enabled = enabled
        self.quietHoursStart = quietHoursStart
        self.quietHoursEnd = quietHoursEnd
    }
}
