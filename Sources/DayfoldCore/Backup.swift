import Foundation
import CryptoKit

/// Calendar snapshots refer to an exact prefix of the append-only result history.
/// A crash between writing the two files leaves the earlier snapshot readable.
public struct Backups {
    public let folder: URL
    public var calendar: URL { folder.appending(path: "Calendar.json") }
    public var previous: URL { folder.appending(path: "Previous.json") }
    public var journal: URL { folder.appending(path: "Achievements.jsonl") }

    public init(folder: URL) { self.folder = folder }

    private struct Snapshot: Codable {
        let version: Int
        let date: Day
        let saved: Date
        let calendar: Plan
        let length: Int
        let digest: Data

        func history(_ data: Data) throws -> Data {
            guard version == 1, length >= 0, length <= data.count,
                  Data(SHA256.hash(data: data.prefix(length))) == digest else {
                throw PlanError("This calendar and its achievement history don’t match. Check that the entire backup folder is available.")
            }
            return data.prefix(length)
        }
    }

    private struct Revision: Codable {
        let saved: Date
        let id: UUID
        let task: Entry?
        let category: Category?
    }

    private static func active(in data: Data) throws -> [UUID: Revision] {
        var current: [UUID: Revision] = [:]
        for line in data.split(separator: 10) {
            let item = try JSONDecoder().decode(Revision.self, from: line)
            if let task = item.task {
                guard item.id == task.id, task.categoryID == item.category?.id, task.achievement != nil else {
                    throw PlanError("Invalid achievement record.")
                }
                current[item.id] = item
            } else {
                current[item.id] = nil
            }
        }
        return current
    }

    private func createFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
    }

    private func readJournal() throws -> Data {
        guard FileManager.default.fileExists(atPath: journal.path) else { return Data() }
        return try Data(contentsOf: journal)
    }

    private static func snapshot(at url: URL) throws -> Snapshot {
        try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: url))
    }

    public var exists: Bool {
        [calendar, previous, journal].contains { FileManager.default.fileExists(atPath: $0.path) }
    }

    public var savedAt: Date? { try? Self.snapshot(at: calendar).saved }

    public func write(_ plan: Plan, today: Day) throws {
        try createFolder()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var history = try readJournal()
        let old = FileManager.default.fileExists(atPath: calendar.path) ? try Self.snapshot(at: calendar) : nil
        _ = try old?.history(history)
        let current = try Self.active(in: history)
        let records = plan.log
        let ids = Set(records.map(\.id))
        let timestamp = Date()
        var changes: [Revision] = []
        for item in records.reversed() {
            let category = plan.category(item.categoryID)
            if item != current[item.id]?.task || current[item.id]?.category != category {
                changes.append(Revision(saved: timestamp, id: item.id, task: item, category: category))
            }
        }
        // Reopening or deleting a task adds a retirement record. Its earlier results stay in the file.
        for id in current.keys where !ids.contains(id) {
            changes.append(Revision(saved: timestamp, id: id, task: nil, category: nil))
        }
        for revision in changes {
            history.append(try encoder.encode(revision))
            history.append(10)
        }
        let window = plan.calendarWindow(today: today)
        if !FileManager.default.fileExists(atPath: journal.path) || !changes.isEmpty {
            // Atomic replacement preserves every byte of the old history on disk.
            try history.write(to: journal, options: .atomic)
        }
        guard old?.calendar != window || old?.date != today || old?.length != history.count else { return }
        let new = Snapshot(version: 1, date: today, saved: timestamp, calendar: window,
                           length: history.count, digest: Data(SHA256.hash(data: history)))
        if let old {
            let before = Snapshot(version: 1, date: today, saved: old.saved,
                                  calendar: old.calendar.calendarWindow(today: today),
                                  length: old.length, digest: old.digest)
            try encoder.encode(before).write(to: previous, options: .atomic)
        }
        try encoder.encode(new).write(to: calendar, options: .atomic)
    }

    /// The secondary folder is dedicated to this backup. Never replace an unrelated journal.
    public func copy(to destination: Backups) throws {
        guard folder.standardizedFileURL != destination.folder.standardizedFileURL else { return }
        let history = try readJournal()
        _ = try Self.snapshot(at: calendar).history(history)
        try destination.createFolder()
        let existing = try destination.readJournal()
        guard history.starts(with: existing) else {
            throw PlanError("The second folder has a different history. Choose a new empty folder.")
        }
        if destination.exists && !FileManager.default.fileExists(atPath: destination.journal.path) {
            throw PlanError("The second backup is incomplete. Choose a new empty folder.")
        }
        if existing.count != history.count || !FileManager.default.fileExists(atPath: destination.journal.path) {
            try history.write(to: destination.journal, options: .atomic)
        }
        if FileManager.default.fileExists(atPath: previous.path) {
            try Data(contentsOf: previous).write(to: destination.previous, options: .atomic)
        }
        try Data(contentsOf: calendar).write(to: destination.calendar, options: .atomic)
    }

    public static func recover(_ file: URL) throws -> Plan {
        let archive = Backups(folder: file.deletingLastPathComponent())
        let history = try archive.readJournal()
        if file.lastPathComponent == archive.journal.lastPathComponent {
            guard FileManager.default.fileExists(atPath: file.path) else { throw PlanError("Choose an achievement history.") }
            let items = try active(in: history).values
            var plan = Plan()
            let groups = Dictionary(grouping: items, by: { $0.task!.categoryID }).compactMap { $0.value.first?.category }
            if !groups.isEmpty { plan.categories = groups }
            for item in items {
                var task = item.task!
                task.start = nil
                plan.entries.append(task)
            }
            return try plan.validated()
        }
        let snapshot = try Self.snapshot(at: file)
        let revisions = try active(in: snapshot.history(history))
        var plan = try snapshot.calendar.validated()
        let ids = Set(plan.entries.map(\.id))
        for (id, value) in revisions where !ids.contains(id) {
            var task = value.task!
            // A historical achievement contributes logged minutes without recreating an old slot.
            task.start = nil
            plan.entries.append(task)
        }
        return try plan.validated()
    }
}

extension Plan {
    func calendarWindow(today: Day) -> Plan {
        let start = today.adding(-14)
        let end = today.adding(14)
        var copy = self
        copy.entries = entries.filter { task in
            if task.start == nil { return task.achievement == nil }
            guard let day = task.day else { return false }
            return day >= start && day <= end
        }
        return copy
    }

    /// Restore missing records only. Never replace existing edits or occupy a busy slot.
    public func addingMissing(from backup: Plan) throws -> Plan {
        if entries.isEmpty { return try backup.validated() }
        var copy = self
        var ids = Set(entries.map(\.id))
        for var task in backup.entries where ids.insert(task.id).inserted {
            let group = backup.category(task.categoryID)
            if let match = copy.categories.first(where: { $0.id == group.id || $0.name.caseInsensitiveCompare(group.name) == .orderedSame }) {
                task.categoryID = match.id
            } else {
                try copy.saveCategory(group)
            }
            if copy.conflict(for: task) != nil { task.start = nil }
            try copy.save(task)
        }
        return try copy.validated()
    }
}
