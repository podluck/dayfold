import Foundation

/// Each calendar snapshot can be restored on its own.
public struct Backups {
    public let folder: URL
    public var calendar: URL { folder.appending(path: "Calendar.json") }
    public var previous: URL { folder.appending(path: "Previous.json") }

    public init(folder: URL) { self.folder = folder }

    private struct Snapshot: Codable {
        let version: Int
        let date: Day
        let saved: Date
        var calendar: Plan
        // Version 1 predates backup IDs. Its calendar is still self-contained.
        let series: UUID?
    }

    private func createFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
    }

    private static func snapshot(at url: URL) throws -> Snapshot {
        var value = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: url))
        guard value.date.isValid, value.version == 1 || (value.version == 2 && value.series != nil) else {
            throw PlanError("Unrecognized calendar backup.")
        }
        value.calendar = try value.calendar.validated()
        return value
    }

    public var exists: Bool {
        // An older backup folder with a missing calendar still needs recovery.
        [calendar, previous, folder.appending(path: "Achievements.jsonl")].contains {
            FileManager.default.fileExists(atPath: $0.path)
        }
    }

    public var savedAt: Date? { try? Self.snapshot(at: calendar).saved }

    public func write(_ plan: Plan, today: Day) throws {
        try createFolder()
        let old = FileManager.default.fileExists(atPath: calendar.path) ? try Self.snapshot(at: calendar) : nil
        let window = plan.calendarWindow(today: today)
        let changed = old?.calendar != window || old?.date != today
        guard changed || old?.version == 1 else { return }
        let series = old?.series ?? UUID()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        if let old, changed {
            let before = Snapshot(version: 2, date: today, saved: old.saved,
                                  calendar: old.calendar.calendarWindow(today: today), series: series)
            try encoder.encode(before).write(to: previous, options: .atomic)
        }
        let new = Snapshot(version: 2, date: today, saved: Date(), calendar: window, series: series)
        try encoder.encode(new).write(to: calendar, options: .atomic)
    }

    /// Keep a second copy without overwriting an unrelated planner.
    public func copy(to destination: Backups) throws {
        guard folder.standardizedFileURL != destination.folder.standardizedFileURL else { return }
        let current = try Self.snapshot(at: calendar)
        try destination.createFolder()
        if destination.exists {
            guard FileManager.default.fileExists(atPath: destination.calendar.path) else {
                throw PlanError("The second backup is incomplete. Choose a new empty folder.")
            }
            let other = try Self.snapshot(at: destination.calendar)
            let matches: Bool
            if let series = other.series {
                matches = series == current.series
            } else {
                // Older mirrors share the original planner's category identifiers.
                let ids = Set(current.calendar.categories.map(\.id))
                matches = other.calendar.categories.contains { ids.contains($0.id) }
            }
            guard matches else {
                throw PlanError("The second folder has a different calendar. Choose a new empty folder.")
            }
        }
        if FileManager.default.fileExists(atPath: previous.path) {
            let before = try Self.snapshot(at: previous)
            // Re-encode an older snapshot without carrying forward retired fields.
            let snapshot = Snapshot(version: 2, date: before.date, saved: before.saved,
                                    calendar: before.calendar, series: current.series)
            try JSONEncoder().encode(snapshot).write(to: destination.previous, options: .atomic)
        }
        try Data(contentsOf: calendar).write(to: destination.calendar, options: .atomic)
    }

    public static func recover(_ file: URL) throws -> Plan {
        try snapshot(at: file).calendar
    }
}

extension Plan {
    func calendarWindow(today: Day) -> Plan {
        let start = today.adding(-14)
        let end = today.adding(14)
        var copy = self
        copy.priorities = priorities.filter { $0.start <= end && $0.end >= start }
        copy.entries = entries.filter { task in
            if task.isPending { return true }
            guard let day = task.day else { return false }
            return day >= start && day <= end
        }
        return copy
    }

    /// Preserve each missing block's original time, even when another task shares it.
    public func addingMissing(from backup: Plan) throws -> Plan {
        if entries.isEmpty && priorities.isEmpty { return try backup.validated() }
        var copy = self
        var priorityIDs = Set(priorities.map(\.id))
        for priority in backup.priorities where priorityIDs.insert(priority.id).inserted {
            try copy.savePriority(priority)
        }
        var ids = Set(entries.map(\.id))
        for var task in backup.entries where ids.insert(task.id).inserted {
            let group = backup.category(task.categoryID)
            if let match = copy.categories.first(where: { $0.id == group.id || $0.name.caseInsensitiveCompare(group.name) == .orderedSame }) {
                task.categoryID = match.id
            } else {
                try copy.saveCategory(group)
            }
            try copy.save(task)
        }
        return try copy.validated()
    }
}
