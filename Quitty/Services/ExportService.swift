import Foundation

final class ExportService: ExportServiceProtocol {
    private struct ExportPayload: Codable {
        let exportedAt: Date
        let habits: [HabitExport]
        let logs: [LogExport]
        let insights: [InsightExport]
        let taperPlans: [TaperPlanExport]
    }

    private struct HabitExport: Codable {
        let id: UUID
        let name: String
        let presetType: String
        let iconName: String
        let colorKey: String
        let measurementType: String
        let baselineValue: Double
        let goalMode: String
        let targetValue: Double
        let startDate: Date
        let baselinePhaseDays: Int
        let active: Bool
        let createdAt: Date
        let updatedAt: Date
        let defaultQuickAddAmount: Double
        let notes: String?
    }

    private struct LogExport: Codable {
        let id: UUID
        let habitID: UUID?
        let timestamp: Date
        let amount: Double
        let unit: String
        let entryType: String
        let triggerTag: String?
        let moodScore: Int?
        let note: String?
    }

    private struct InsightExport: Codable {
        let id: UUID
        let habitID: UUID?
        let generatedAt: Date
        let dataWindowStart: Date
        let dataWindowEnd: Date
        let title: String
        let summary: String
        let findings: [String]
        let evidencePoints: [String]
        let recommendations: [String]
        let engineType: String
        let confidence: Double
    }

    private struct TaperPlanExport: Codable {
        let id: UUID
        let habitID: UUID?
        let startDate: Date
        let pacePercentPerWeek: Double
        let active: Bool
        let steps: [TaperStepExport]
    }

    private struct TaperStepExport: Codable {
        let id: UUID
        let weekIndex: Int
        let startDate: Date
        let targetValue: Double
    }

    func exportHabitsAsJSON(habits: [Habit], logs: [LogEntry], insights: [Insight], taperPlans: [TaperPlan]) throws -> URL {
        let payload = ExportPayload(
            exportedAt: .now,
            habits: habits.map {
                HabitExport(
                    id: $0.id,
                    name: $0.name,
                    presetType: $0.presetType.rawValue,
                    iconName: $0.iconName,
                    colorKey: $0.colorKey,
                    measurementType: $0.measurementType.rawValue,
                    baselineValue: $0.baselineValue,
                    goalMode: $0.goalMode.rawValue,
                    targetValue: $0.targetValue,
                    startDate: $0.startDate,
                    baselinePhaseDays: $0.baselinePhaseDays,
                    active: $0.active,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt,
                    defaultQuickAddAmount: $0.defaultQuickAddAmount,
                    notes: $0.notes
                )
            },
            logs: logs.map {
                LogExport(
                    id: $0.id,
                    habitID: $0.habit?.id,
                    timestamp: $0.timestamp,
                    amount: $0.amount,
                    unit: $0.unit.rawValue,
                    entryType: $0.entryType.rawValue,
                    triggerTag: $0.triggerTag,
                    moodScore: $0.moodScore,
                    note: $0.note
                )
            },
            insights: insights.map {
                InsightExport(
                    id: $0.id,
                    habitID: $0.habit?.id,
                    generatedAt: $0.generatedAt,
                    dataWindowStart: $0.dataWindowStart,
                    dataWindowEnd: $0.dataWindowEnd,
                    title: $0.title,
                    summary: $0.summary,
                    findings: $0.findings,
                    evidencePoints: $0.evidencePoints,
                    recommendations: $0.recommendations,
                    engineType: $0.engineType.rawValue,
                    confidence: $0.confidence
                )
            },
            taperPlans: taperPlans.map {
                TaperPlanExport(
                    id: $0.id,
                    habitID: $0.habit?.id,
                    startDate: $0.startDate,
                    pacePercentPerWeek: $0.pacePercentPerWeek,
                    active: $0.active,
                    steps: $0.steps
                        .sorted { $0.weekIndex < $1.weekIndex }
                        .map {
                            TaperStepExport(
                                id: $0.id,
                                weekIndex: $0.weekIndex,
                                startDate: $0.startDate,
                                targetValue: $0.targetValue
                            )
                        }
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let data = try encoder.encode(payload)
        let url = temporaryFileURL(name: "taperlab-export", extension: "json")
        try data.write(to: url, options: .atomic)
        return url
    }

    func exportHabitLogsAsCSV(habit: Habit, logs: [LogEntry]) throws -> URL {
        let rows = logs
            .filter { $0.habit?.id == habit.id }
            .sorted { $0.timestamp < $1.timestamp }

        var csv = "timestamp,amount,unit,entryType,triggerTag,moodScore,note\n"
        for row in rows {
            let timestamp = ISO8601DateFormatter().string(from: row.timestamp)
            let fields: [String] = [
                timestamp,
                String(row.amount),
                row.unit.rawValue,
                row.entryType.rawValue,
                sanitizeCSV(row.triggerTag ?? ""),
                row.moodScore.map(String.init) ?? "",
                sanitizeCSV(row.note ?? "")
            ]
            csv.append(fields.joined(separator: ","))
            csv.append("\n")
        }

        let url = temporaryFileURL(name: "taperlab-\(habit.name.lowercased().replacingOccurrences(of: " ", with: "-"))", extension: "csv")
        try csv.data(using: .utf8)?.write(to: url, options: .atomic)
        return url
    }

    private func sanitizeCSV(_ text: String) -> String {
        if text.contains(",") || text.contains("\"") || text.contains("\n") {
            let escaped = text.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return text
    }

    private func temporaryFileURL(name: String, extension ext: String) -> URL {
        let timestamp = ISO8601DateFormatter().string(from: .now).replacingOccurrences(of: ":", with: "-")
        return FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-\(timestamp).\(ext)")
    }
}
