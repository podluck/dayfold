import Foundation

public enum Swatch: String, Codable, CaseIterable {
    case blue, leaf, lilac, apricot, rose, teal, ochre, slate
}

public struct Category: Codable, Equatable, Identifiable {
    public var id = UUID()
    public var name: String
    public var swatch: Swatch

    public init(_ name: String, _ swatch: Swatch) {
        self.name = name
        self.swatch = swatch
    }
}

public struct Entry: Identifiable, Codable, Equatable {
    public var id = UUID()
    public var title: String
    public var notes: String
    public var categoryID: UUID
    // A date alone puts a task in the day's list. Only a start places a block.
    public var day: Day?
    // Earlier versions assigned every list task a date, even if none was chosen.
    public internal(set) var previousListDay: Day?
    public var start: Int?
    public var minutes: Int

    public var scheduledDay: Day? { start == nil ? nil : day }
    public var isPending: Bool { start == nil }

    public init(_ title: String, notes: String = "", category: UUID, day: Day? = nil,
                start: Int? = nil, minutes: Int = 60) {
        self.title = title
        self.notes = notes
        categoryID = category
        self.day = day
        self.start = start
        self.minutes = minutes
    }

    public var timeRange: String {
        guard let start else { return duration(minutes) }
        return clockTime(start) + "–" + clockTime(start + minutes)
    }

    public func placement(on date: Day, at minute: Int?) -> Self {
        var copy = self
        copy.day = date
        copy.start = minute
        return copy
    }

    public mutating func clearDate() {
        start = nil
        day = nil
        previousListDay = nil
    }

    /// Use the quarter hour already in progress, even in its final minute.
    public mutating func startNow(at instant: Date = Date()) {
        let today = Day(instant)
        guard day == nil || day == today else { return }
        let clock = Day.calendar.dateComponents([.hour, .minute], from: instant)
        guard let hour = clock.hour, let minute = clock.minute else { return }
        day = today
        previousListDay = nil
        start = hour * 60 + (minute / 15) * 15
    }

    public static func snapped(_ minute: Double) -> Int {
        min(1425, max(0, Int((minute / 15).rounded()) * 15))
    }
}

public struct PlanError: LocalizedError {
    public let errorDescription: String?
    public init(_ message: String) { errorDescription = message }
}

public struct Totals: Equatable {
    /// Full durations for category reporting, including simultaneous tasks.
    public private(set) var planned = 0
    /// Distinct minutes occupied on the calendar across the included days.
    public private(set) var calendarMinutes = 0
    public private(set) var count = 0

    public init(_ entries: [Entry]) {
        var occupied: [Day: IndexSet] = [:]
        for entry in entries {
            guard let day = entry.day, let start = entry.start else { continue }
            occupied[day, default: IndexSet()].insert(integersIn: start..<(start + entry.minutes))
            planned += entry.minutes
            count += 1
        }
        calendarMinutes = occupied.values.reduce(0) { $0 + $1.count }
    }
}

public struct Plan: Codable, Equatable {
    public private(set) var version = 4
    public internal(set) var categories: [Category] = [
        Category("Work", .blue), Category("Outdoors", .leaf),
        Category("Study", .lilac), Category("Personal", .apricot)
    ]
    public internal(set) var entries: [Entry] = []
    public internal(set) var priorities: [DayPriority] = []

    // Earlier plans stored a required goal and could include a result. A finished
    // list item stays archived, while a calendar block keeps its original slot.
    private struct LegacyEntry: Decodable {
        struct ResultMarker: Decodable {}
        let id: UUID
        let title: String
        let goal: String
        let categoryID: UUID
        let day: Day?
        let previousListDay: Day?
        let start: Int?
        let minutes: Int
        let achievement: ResultMarker?

        var task: Entry? {
            guard start != nil || achievement == nil else { return nil }
            var item = Entry(title, notes: goal, category: categoryID, day: day, start: start, minutes: minutes)
            item.id = id
            item.previousListDay = previousListDay
            return item
        }
    }

    public init() {}

    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        version = try fields.decode(Int.self, forKey: .version)
        categories = try fields.decode([Category].self, forKey: .categories)
        if version < 4 {
            entries = try fields.decode([LegacyEntry].self, forKey: .entries).compactMap(\.task)
        } else {
            entries = try fields.decode([Entry].self, forKey: .entries)
        }
        if version >= 3 {
            priorities = try fields.decode([DayPriority].self, forKey: .priorities)
        }
    }

    public func category(_ id: UUID) -> Category {
        categories.first { $0.id == id } ?? categories[0]
    }

    public func week(containing date: Day) -> [Entry] {
        let start = date.monday
        let end = start.adding(7)
        return entries.filter { entry in
            guard let day = entry.scheduledDay else { return false }
            return day >= start && day < end
        }
    }

    public func validate(_ entry: Entry) throws {
        guard !entry.title.isEmpty else { throw PlanError("Enter a task name.") }
        guard categories.contains(where: { $0.id == entry.categoryID }) else {
            throw PlanError("Choose a category.")
        }
        guard (15...1440).contains(entry.minutes), entry.minutes % 15 == 0 else {
            throw PlanError("Use a duration in 15-minute steps, up to 24 hours.")
        }
        if let start = entry.start {
            guard entry.day != nil else { throw PlanError("Choose a date for the time block.") }
            guard start >= 0, start <= 1440 - entry.minutes, start % 15 == 0 else {
                throw PlanError("This block needs to finish by midnight. Try an earlier time or a shorter block.")
            }
        }
    }

    public mutating func save(_ entry: Entry) throws {
        var item = entry
        if item.day != nil { item.previousListDay = nil }
        item.title = item.title.trimmed
        item.notes = item.notes.trimmed
        try validate(item)
        if let i = entries.firstIndex(where: { $0.id == item.id }) {
            entries[i] = item
        } else {
            entries.append(item)
        }
    }

    public mutating func delete(_ id: UUID) {
        entries.removeAll { $0.id == id }
    }

    public mutating func saveCategory(_ value: Category) throws {
        var category = value
        category.name = category.name.trimmed
        guard !category.name.isEmpty else { throw PlanError("Name your category.") }
        guard !categories.contains(where: {
            $0.id != category.id && $0.name.localizedCaseInsensitiveCompare(category.name) == .orderedSame
        }) else { throw PlanError("That category name is already in use.") }
        if let i = categories.firstIndex(where: { $0.id == value.id }) {
            categories[i] = category
        } else {
            categories.append(category)
        }
    }

    public mutating func deleteCategory(_ id: UUID) throws {
        guard categories.count > 1 else { throw PlanError("Keep at least one category.") }
        guard !entries.contains(where: { $0.categoryID == id }) else {
            throw PlanError("This category still has tasks. Reassign them before removing it.")
        }
        categories.removeAll { $0.id == id }
    }

    public static func load(from file: URL) throws -> Plan {
        guard FileManager.default.fileExists(atPath: file.path) else { return Plan() }
        let original = try Data(contentsOf: file)
        let decoded = try JSONDecoder().decode(Self.self, from: original)
        let plan = try decoded.validated()
        if decoded.version < 4 {
            // Only archive a planner when an edit in the new format would discard results.
            struct LegacyFile: Decodable { let entries: [LegacyEntry] }
            let legacy = try JSONDecoder().decode(LegacyFile.self, from: original)
            if legacy.entries.contains(where: { $0.achievement != nil }) {
                try preserveOriginal(original, beside: file)
            }
        }
        return plan
    }

    private static func preserveOriginal(_ original: Data, beside file: URL) throws {
        let base = file.deletingPathExtension()
        var archive = base.appendingPathExtension("before-1.2.json")
        var index = 1
        while FileManager.default.fileExists(atPath: archive.path) {
            if try Data(contentsOf: archive) == original { return }
            index += 1
            archive = base.appendingPathExtension("before-1.2-\(index).json")
        }
        try original.write(to: archive, options: .withoutOverwriting)
    }

    func validated() throws -> Plan {
        var plan = self
        guard (1...4).contains(plan.version), !plan.categories.isEmpty,
              Set(plan.categories.map(\.id)).count == plan.categories.count,
              Set(plan.priorities.map(\.id)).count == plan.priorities.count,
              Set(plan.entries.map(\.id)).count == plan.entries.count else {
            throw PlanError("Unrecognized planner file.")
        }
        if plan.version == 1 {
            for index in plan.entries.indices {
                guard let day = plan.entries[index].day else { throw PlanError("Missing date in older planner file.") }
                if plan.entries[index].isPending {
                    plan.entries[index].previousListDay = day
                    plan.entries[index].day = nil
                }
            }
        }
        plan.version = 4
        for priority in plan.priorities { try priority.validate() }
        for item in plan.entries {
            for date in [item.day, item.previousListDay].compactMap({ $0 }) {
                guard date.isValid else {
                    throw PlanError("Invalid date in planner file.")
                }
            }
            if item.previousListDay != nil && item.day != nil {
                throw PlanError("Invalid date in planner file.")
            }
            try plan.validate(item)
        }
        return plan
    }

    public func write(to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let data = try JSONEncoder().encode(self)
        try data.write(to: file, options: .atomic)
    }
}

public extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
