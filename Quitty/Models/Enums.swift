import Foundation

enum MeasurementType: String, Codable, CaseIterable, Identifiable {
    case countPerDay
    case countPerWeek
    case durationPerDay
    case durationPerWeek

    var id: String { rawValue }

    var isDuration: Bool {
        switch self {
        case .durationPerDay, .durationPerWeek:
            true
        default:
            false
        }
    }

    var isWeekly: Bool {
        switch self {
        case .countPerWeek, .durationPerWeek:
            true
        default:
            false
        }
    }

    var periodLabel: String {
        isWeekly ? "week" : "day"
    }
}

enum GoalMode: String, Codable, CaseIterable, Identifiable {
    case reduce
    case quit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reduce: "Cut down"
        case .quit: "Stop"
        }
    }
}

enum EntryType: String, Codable, CaseIterable, Identifiable {
    case consumption
    case urge

    var id: String { rawValue }
}

enum PresetType: String, Codable, CaseIterable, Identifiable {
    case coffee
    case socialMedia
    case nicotine
    case alcohol
    case sugar
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coffee: "Coffee & Caffeine"
        case .socialMedia: "Social Media"
        case .nicotine: "Nicotine"
        case .alcohol: "Alcohol"
        case .sugar: "Sugar"
        case .custom: "Custom"
        }
    }

    var iconName: String {
        switch self {
        case .coffee: "cup.and.saucer.fill"
        case .socialMedia: "iphone.gen3"
        case .nicotine: "lungs.fill"
        case .alcohol: "wineglass.fill"
        case .sugar: "birthday.cake.fill"
        case .custom: "circle.grid.2x2.fill"
        }
    }

    var semanticColorKey: String {
        switch self {
        case .coffee: "accent"
        case .socialMedia: "warning"
        case .nicotine: "danger"
        case .alcohol: "primary"
        case .sugar: "success"
        case .custom: "neutral"
        }
    }
}

enum Unit: String, Codable, CaseIterable, Identifiable {
    case cups
    case mgCaffeine
    case minutes
    case custom

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .cups: "cups"
        case .mgCaffeine: "mg"
        case .minutes: "min"
        case .custom: "times"
        }
    }

    var singularLabel: String {
        switch self {
        case .cups: "cup"
        case .mgCaffeine: "mg"
        case .minutes: "min"
        case .custom: "time"
        }
    }
}

enum ReminderScheduleType: String, Codable, CaseIterable, Identifiable {
    case dailyCheckIn
    case predictedTrigger

    var id: String { rawValue }
}

enum InsightEngineType: String, Codable, CaseIterable, Identifiable {
    case ai
    case ruleBased

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .ai: "Apple Intelligence"
        case .ruleBased: "On-device rules"
        }
    }
}

extension PresetType {
    static let defaultPresets: [PresetType] = [.coffee, .socialMedia, .nicotine, .alcohol, .sugar, .custom]
}

extension MeasurementType {
    var defaultUnit: Unit {
        switch self {
        case .durationPerDay, .durationPerWeek:
            return .minutes
        default:
            return .cups
        }
    }
}
