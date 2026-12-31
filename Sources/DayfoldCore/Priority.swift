import Foundation

/// A reminder occupies whole local calendar days, including the last day.
public struct DayPriority: Codable, Equatable, Identifiable {
    public let id: UUID
    public var text: String
    public var start: Day
    public var end: Day

    public init(_ text: String, from start: Day, through end: Day? = nil) {
        self.id = UUID()
        self.text = text
        self.start = start
        self.end = end ?? start
    }

    public func includes(_ day: Day) -> Bool {
        start <= day && day <= end
    }

    public var dayCount: Int {
        (Day.calendar.dateComponents([.day], from: start.date, to: end.date).day ?? 0) + 1
    }

    public mutating func moveStart(to day: Day) {
        end = day.adding(max(0, dayCount - 1))
        start = day
    }

    func validate() throws {
        guard !text.trimmed.isEmpty else { throw PlanError("Write a reminder first.") }
        guard start.isValid, end.isValid, end >= start else {
            throw PlanError("Choose an end date on or after the start date.")
        }
    }
}

extension Plan {
    public func priorities(on day: Day) -> [DayPriority] {
        priorities.filter { $0.includes(day) }
    }

    public mutating func savePriority(_ value: DayPriority) throws {
        var item = value
        item.text = item.text.trimmed
        try item.validate()
        if let index = priorities.firstIndex(where: { $0.id == item.id }) {
            priorities[index] = item
        } else {
            priorities.append(item)
        }
    }

    public mutating func deletePriority(_ id: UUID) {
        priorities.removeAll { $0.id == id }
    }
}
