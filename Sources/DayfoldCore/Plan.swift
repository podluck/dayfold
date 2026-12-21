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

public struct Achievement: Codable, Equatable {
    public var result: String
    public var minutes: Int
    public var logged: Date
    // Keep an untimed task’s original date for reopening.
    public var listDay: Day?

    public init(result: String, minutes: Int, logged: Date = Date()) {
        self.result = result
        self.minutes = minutes
        self.logged = logged
    }
}

public struct Entry: Identifiable, Codable, Equatable {
    public var id = UUID()
    public var title: String
    public var goal: String
    public var categoryID: UUID
    // A date alone puts a task in the day's list. Only a start places a block.
    public var day: Day?
    // Earlier versions assigned every list task a date, even if none was chosen.
    public internal(set) var previousListDay: Day?
    public var start: Int?
    public var minutes: Int
    public var achievement: Achievement?

    public var scheduledDay: Day? { start == nil ? nil : day }
    public var isPending: Bool { start == nil && achievement == nil }

    public init(_ title: String, goal: String = "", category: UUID, day: Day? = nil,
                start: Int? = nil, minutes: Int = 60) {
        self.title = title
        self.goal = goal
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

    public mutating func finish(result: String, minutes: Int, on completionDay: Day) {
        var log = Achievement(result: result, minutes: minutes, logged: achievement?.logged ?? Date())
        if start == nil {
            log.listDay = achievement == nil ? day : achievement?.listDay
            day = completionDay
        }
        achievement = log
    }

    public mutating func reopen() {
        guard let log = achievement else { return }
        if start == nil { day = log.listDay }
        achievement = nil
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
    public var planned = 0
    public var completed = 0
    public var count = 0

    public init(_ entries: [Entry]) {
        for entry in entries {
            if entry.start != nil { planned += entry.minutes }
            if let achievement = entry.achievement {
                completed += achievement.minutes
                count += 1
            }
        }
    }
}

public struct Plan: Codable, Equatable {
    public private(set) var version = 2
    public internal(set) var categories: [Category] = [
        Category("Work", .blue), Category("Outdoors", .leaf),
        Category("Study", .lilac), Category("Personal", .apricot)
    ]
    public internal(set) var entries: [Entry] = []

    public init() {}

    public func category(_ id: UUID) -> Category {
        categories.first { $0.id == id } ?? categories[0]
    }

    public func week(containing date: Day) -> [Entry] {
        let start = date.monday
        let end = start.adding(7)
        return entries.filter { entry in
            guard let day = entry.day else { return false }
            return day >= start && day < end
        }
    }

    public var log: [Entry] {
        entries.filter { $0.achievement != nil }.sorted {
            if let lhs = $0.day, let rhs = $1.day, lhs != rhs { return lhs > rhs }
            return $0.achievement!.logged > $1.achievement!.logged
        }
    }

    public func conflict(for entry: Entry) -> Entry? {
        guard let start = entry.start else { return nil }
        return entries.first { other in
            guard other.id != entry.id, other.day == entry.day, let time = other.start else { return false }
            return start < time + other.minutes && time < start + entry.minutes
        }
    }

    public func validate(_ entry: Entry) throws {
        guard !entry.title.isEmpty else { throw PlanError("Enter a task name.") }
        guard !entry.goal.isEmpty else { throw PlanError("Give this task a goal.") }
        guard categories.contains(where: { $0.id == entry.categoryID }) else {
            throw PlanError("Choose a category.")
        }
        guard (15...1440).contains(entry.minutes), entry.minutes % 15 == 0 else {
            throw PlanError("Use a duration in 15-minute steps, up to 24 hours.")
        }
        if entry.day == nil && !entry.isPending {
            throw PlanError("Choose a date for the time block or achievement.")
        }
        if let start = entry.start {
            guard start >= 0, start <= 1440 - entry.minutes, start % 15 == 0 else {
                throw PlanError("This block needs to finish by midnight. Try an earlier time or a shorter block.")
            }
            if let other = conflict(for: entry) {
                throw PlanError("“\(other.title)” is scheduled at \(other.timeRange). Choose a free time.")
            }
        }
        if let value = entry.achievement {
            guard !value.result.isEmpty else { throw PlanError("Describe what you achieved.") }
            guard (1...1440).contains(value.minutes) else { throw PlanError("Enter 1 to 1440 minutes.") }
        }
    }

    public mutating func save(_ entry: Entry) throws {
        var item = entry
        if item.day != nil { item.previousListDay = nil }
        item.title = item.title.trimmed
        item.goal = item.goal.trimmed
        if let result = item.achievement?.result { item.achievement?.result = result.trimmed }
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
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: file)).validated()
    }

    func validated() throws -> Plan {
        var plan = self
        guard (1...2).contains(plan.version), !plan.categories.isEmpty,
              Set(plan.categories.map(\.id)).count == plan.categories.count,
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
            plan.version = 2
        }
        for item in plan.entries {
            for date in [item.day, item.previousListDay, item.achievement?.listDay].compactMap({ $0 }) {
                guard (1...9999).contains(date.year), (1...12).contains(date.month),
                      (1...31).contains(date.day), Day(date.date) == date else {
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
