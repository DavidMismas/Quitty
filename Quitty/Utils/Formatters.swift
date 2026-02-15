import Foundation

extension Double {
    func formattedValue(maxFractionDigits: Int = 1) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = maxFractionDigits
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? "0"
    }

    func formattedWithUnit(_ unit: Unit) -> String {
        if unit == .minutes {
            return formattedAsDurationMinutes()
        }

        let rounded = formattedValue(maxFractionDigits: unit == .mgCaffeine ? 0 : 1)
        if rounded == "1" {
            return "\(rounded) \(unit.singularLabel)"
        }
        return "\(rounded) \(unit.shortLabel)"
    }

    private func formattedAsDurationMinutes() -> String {
        let totalMinutes = max(0, Int(self.rounded()))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        }
        if hours > 0 {
            return "\(hours)h"
        }
        return "\(minutes) min"
    }
}

extension Int {
    var shortWeekday: String {
        let symbols = Calendar.current.shortWeekdaySymbols
        let index = Swift.max(1, Swift.min(7, self)) - 1
        return symbols[index]
    }
}

extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    static let shortDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()
}
