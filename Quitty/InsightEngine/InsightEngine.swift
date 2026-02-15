import Foundation

struct InsightReport {
    let title: String
    let summary: String
    let findings: [String]
    let evidencePoints: [String]
    let recommendations: [String]
    let dataWindowStart: Date
    let dataWindowEnd: Date
    let engineType: InsightEngineType
    let confidence: Double
}

@MainActor
protocol InsightEngine {
    func generateWeeklyReport(for habit: Habit, logs: [LogEntry]) async -> InsightReport
}
