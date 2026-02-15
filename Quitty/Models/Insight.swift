import Foundation
import SwiftData

@Model
final class Insight {
    @Attribute(.unique) var id: UUID
    @Relationship var habit: Habit?
    var generatedAt: Date
    var dataWindowStart: Date
    var dataWindowEnd: Date
    var title: String
    var summary: String
    var findings: [String]
    var evidencePoints: [String]
    var recommendations: [String]
    var engineType: InsightEngineType
    var confidence: Double

    init(
        id: UUID = UUID(),
        habit: Habit,
        generatedAt: Date = .now,
        dataWindowStart: Date,
        dataWindowEnd: Date,
        title: String,
        summary: String,
        findings: [String],
        evidencePoints: [String],
        recommendations: [String],
        engineType: InsightEngineType,
        confidence: Double
    ) {
        self.id = id
        self.habit = habit
        self.generatedAt = generatedAt
        self.dataWindowStart = dataWindowStart
        self.dataWindowEnd = dataWindowEnd
        self.title = title
        self.summary = summary
        self.findings = findings
        self.evidencePoints = evidencePoints
        self.recommendations = recommendations
        self.engineType = engineType
        self.confidence = confidence
    }
}
