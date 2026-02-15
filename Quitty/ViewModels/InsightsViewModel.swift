import Foundation
import Combine
import SwiftData

@MainActor
final class InsightsViewModel: ObservableObject {
    @Published var generatingHabitIDs: Set<UUID> = []

    private let insightService: InsightServiceProtocol

    init(insightService: InsightServiceProtocol) {
        self.insightService = insightService
    }

    func isGenerating(for habit: Habit) -> Bool {
        generatingHabitIDs.contains(habit.id)
    }

    func generateReport(for habit: Habit, logs: [LogEntry], in context: ModelContext) async {
        generatingHabitIDs.insert(habit.id)
        defer { generatingHabitIDs.remove(habit.id) }

        _ = await insightService.generateAndPersistWeeklyInsight(for: habit, logs: logs, in: context)
    }
}
