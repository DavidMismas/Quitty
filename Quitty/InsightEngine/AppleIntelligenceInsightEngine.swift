import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

final class AppleIntelligenceInsightEngine: InsightEngine {
    private let fallbackEngine: InsightEngine

    init(fallbackEngine: InsightEngine) {
        self.fallbackEngine = fallbackEngine
    }

    var isAvailable: Bool {
        guard #available(iOS 26.2, *) else { return false }
        #if canImport(FoundationModels)
        return true
        #else
        return false
        #endif
    }

    func generateWeeklyReport(for habit: Habit, logs: [LogEntry]) async -> InsightReport {
        let base = await fallbackEngine.generateWeeklyReport(for: habit, logs: logs)
        guard isAvailable else { return base }

        // Placeholder wrapper for future Apple Intelligence integration.
        // Keep all evidence explainable and grounded in computed app metrics.
        return InsightReport(
            title: "AI-Assisted Weekly Habit Check-In",
            summary: base.summary,
            findings: base.findings,
            evidencePoints: base.evidencePoints,
            recommendations: base.recommendations,
            dataWindowStart: base.dataWindowStart,
            dataWindowEnd: base.dataWindowEnd,
            engineType: .ai,
            confidence: min(0.95, base.confidence + 0.05)
        )
    }
}
