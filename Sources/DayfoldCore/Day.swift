import Foundation

/// A local civil date. A block stays at the same clock time across time zones
/// and daylight saving changes. Only the day is encoded here.
public struct Day: Hashable, Codable, Comparable, Identifiable {
    public let year: Int
    public let month: Int
    public let day: Int
    public var id: Self { self }

    public static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        return c
    }

    public init(_ date: Date = Date()) {
        let c = Self.calendar.dateComponents([.year, .month, .day], from: date)
        year = c.year!
        month = c.month!
        day = c.day!
    }

    public var date: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    var isValid: Bool {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day),
              let value = Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
        else { return false }
        return Day(value) == self
    }

    public func adding(_ days: Int) -> Day {
        Day(Self.calendar.date(byAdding: .day, value: days, to: date)!)
    }

    public func addingMonths(_ months: Int) -> Day {
        Day(Self.calendar.date(byAdding: .month, value: months, to: date)!)
    }

    public var monday: Day {
        adding(-((Self.calendar.component(.weekday, from: date) + 5) % 7))
    }

    public var week: [Day] {
        let start = monday
        return (0..<7).map { start.adding($0) }
    }

    public var monthGrid: [Day] {
        let first = adding(1 - day).monday
        return (0..<42).map { first.adding($0) }
    }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    public func label(_ format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Self.calendar
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}

public func clockTime(_ minutes: Int) -> String {
    String(format: "%02d:%02d", minutes / 60, minutes % 60)
}

public func duration(_ minutes: Int) -> String {
    if minutes < 60 { return "\(minutes)m" }
    if minutes % 60 == 0 { return "\(minutes / 60)h" }
    return "\(minutes / 60)h \(minutes % 60)m"
}
