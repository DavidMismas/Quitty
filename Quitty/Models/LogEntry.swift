import Foundation
import SwiftData

@Model
final class LogEntry {
    @Attribute(.unique) var id: UUID
    @Relationship var habit: Habit?
    var timestamp: Date
    var amount: Double
    var unit: Unit
    var entryType: EntryType
    var triggerTag: String?
    var moodScore: Int?
    var note: String?

    init(
        id: UUID = UUID(),
        habit: Habit,
        timestamp: Date = .now,
        amount: Double,
        unit: Unit,
        entryType: EntryType = .consumption,
        triggerTag: String? = nil,
        moodScore: Int? = nil,
        note: String? = nil
    ) {
        self.id = id
        self.habit = habit
        self.timestamp = timestamp
        self.amount = amount
        self.unit = unit
        self.entryType = entryType
        self.triggerTag = triggerTag
        self.moodScore = moodScore
        self.note = note
    }
}
