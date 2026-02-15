import Foundation
import SwiftData

@MainActor
final class InsightService: InsightServiceProtocol {
    private let ruleBasedEngine: InsightEngine
    private let appleEngine: AppleIntelligenceInsightEngine

    init(
        ruleBasedEngine: InsightEngine,
        appleEngine: AppleIntelligenceInsightEngine
    ) {
        self.ruleBasedEngine = ruleBasedEngine
        self.appleEngine = appleEngine
    }

    func generateAndPersistWeeklyInsight(for habit: Habit, logs: [LogEntry], in context: ModelContext) async -> Insight {
        let engine: InsightEngine = appleEngine.isAvailable ? appleEngine : ruleBasedEngine
        let report = await engine.generateWeeklyReport(for: habit, logs: logs)

        let insight = Insight(
            habit: habit,
            generatedAt: .now,
            dataWindowStart: report.dataWindowStart,
            dataWindowEnd: report.dataWindowEnd,
            title: report.title,
            summary: report.summary,
            findings: report.findings,
            evidencePoints: report.evidencePoints,
            recommendations: report.recommendations,
            engineType: report.engineType,
            confidence: report.confidence
        )
        context.insert(insight)

        do {
            try context.save()
        } catch {
            assertionFailure("Failed to persist insight: \(error)")
        }

        return insight
    }
}
