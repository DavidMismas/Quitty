import Foundation
import SwiftData

@MainActor
final class LoggingService: LoggingServiceProtocol {
    private var sessionStarts: [UUID: Date] = [:]

    func quickAdd(to habit: Habit, timestamp: Date = .now, in context: ModelContext) {
        addConsumption(
            to: habit,
            amount: habit.defaultQuickAddAmount,
            timestamp: timestamp,
            triggerTag: nil,
            moodScore: nil,
            note: nil,
            in: context
        )
    }

    func addConsumption(
        to habit: Habit,
        amount: Double,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        let entry = LogEntry(
            habit: habit,
            timestamp: timestamp,
            amount: amount,
            unit: habit.displayUnit,
            entryType: .consumption,
            triggerTag: triggerTag?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
            moodScore: moodScore,
            note: note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        )
        context.insert(entry)
        habit.updatedAt = .now
        save(context)
    }

    func addUrge(
        to habit: Habit,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        let entry = LogEntry(
            habit: habit,
            timestamp: timestamp,
            amount: 0,
            unit: habit.displayUnit,
            entryType: .urge,
            triggerTag: triggerTag?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
            moodScore: moodScore,
            note: note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        )
        context.insert(entry)
        habit.updatedAt = .now
        save(context)
    }

    func update(
        entry: LogEntry,
        amount: Double,
        timestamp: Date,
        triggerTag: String?,
        moodScore: Int?,
        note: String?,
        in context: ModelContext
    ) {
        entry.amount = amount
        entry.timestamp = timestamp
        entry.triggerTag = triggerTag?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        entry.moodScore = moodScore
        entry.note = note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        entry.habit?.updatedAt = .now
        save(context)
    }

    func delete(entry: LogEntry, in context: ModelContext) {
        entry.habit?.updatedAt = .now
        context.delete(entry)
        save(context)
    }

    func startDurationSession(for habit: Habit, at start: Date = .now) {
        sessionStarts[habit.id] = start
    }

    func stopDurationSession(for habit: Habit, at end: Date = .now, in context: ModelContext) -> LogEntry? {
        guard let start = sessionStarts.removeValue(forKey: habit.id), end > start else {
            return nil
        }

        let minutes = end.timeIntervalSince(start) / 60
        let clamped = max(1, round(minutes))
        let entry = LogEntry(
            habit: habit,
            timestamp: end,
            amount: clamped,
            unit: .minutes,
            entryType: .consumption,
            triggerTag: "timer",
            moodScore: nil,
            note: "Timer session"
        )
        context.insert(entry)
        habit.updatedAt = .now
        save(context)
        return entry
    }

    func activeSessionStart(for habit: Habit) -> Date? {
        sessionStarts[habit.id]
    }

    private func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            assertionFailure("Failed to save model context: \(error)")
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        self.isEmpty ? nil : self
    }
}
