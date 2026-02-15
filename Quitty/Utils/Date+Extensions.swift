import Foundation

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var weekStart: Date {
        let components = Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return Calendar.current.date(from: components) ?? self
    }

    var hourOfDay: Int {
        Calendar.current.component(.hour, from: self)
    }

    var dayOfWeekIndex: Int {
        Calendar.current.component(.weekday, from: self)
    }
}

extension DateInterval {
    var days: Int {
        max(1, Calendar.current.dateComponents([.day], from: start.startOfDay, to: end.startOfDay).day ?? 1)
    }
}

extension Calendar {
    func date(byAddingDays days: Int, to date: Date) -> Date {
        self.date(byAdding: .day, value: days, to: date) ?? date
    }

    func date(byAddingWeeks weeks: Int, to date: Date) -> Date {
        self.date(byAdding: .weekOfYear, value: weeks, to: date) ?? date
    }
}
