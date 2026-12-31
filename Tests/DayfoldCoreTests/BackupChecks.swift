import Foundation
import DayfoldCore

func checkBackups(at root: URL, on today: Day) throws {
    let store = Backups(folder: root.appending(path: "Local"))
    let external = Backups(folder: root.appending(path: "Other"))
    var plan = Plan()
    let group = plan.categories[0].id
    for offset in [-15, -14, 0, 14, 15] {
        try plan.save(Entry("Block \(offset)", category: group, day: today.adding(offset), start: 540))
    }
    let pending = Entry("Inbox", category: group, day: today.adding(-90))
    try plan.save(pending)
    let undated = Entry("Read later", notes: "Choose an essay", category: group)
    try plan.save(undated)
    try store.write(plan, today: today)
    let journal = store.folder.appending(path: "Achievements.jsonl")
    assert(!FileManager.default.fileExists(atPath: journal.path))
    let original = try Data(contentsOf: store.calendar)
    let recovered = try Backups.recover(store.calendar)
    assert(recovered.entries.count == 5 && recovered.entries.contains(undated))
    assert(Set(recovered.entries.compactMap(\.scheduledDay)) == Set([-14, 0, 14].map(today.adding)))
    assert(recovered.entries.contains(pending))
    try store.write(plan, today: today)
    let unchanged = try Data(contentsOf: store.calendar)
    assert(unchanged == original)
    try store.copy(to: external)
    var edit = undated
    edit.notes = "Bring a book"
    try plan.save(edit)
    try store.write(plan, today: today)
    let prior = try Backups.recover(store.previous)
    assert(prior == recovered)
    try store.copy(to: external)
    let mirrored = try Backups.recover(external.calendar)
    assert(mirrored.entries.contains(edit))
    let mirroredPrior = try Backups.recover(external.previous)
    assert(mirroredPrior == prior)
    var remaining = plan
    remaining.delete(pending.id)
    let merged = try remaining.addingMissing(from: recovered)
    assert(merged.entries.count == plan.entries.count && merged.entries.contains(edit) && merged.entries.contains(pending))
    var busy = Plan()
    let collision = Entry("Collision", category: busy.categories[0].id, day: today, start: 540)
    try busy.save(collision)
    let restored = try busy.addingMissing(from: recovered)
    assert(restored.entries.contains(collision))
    assert(restored.entries.first { $0.title == "Block 0" }?.start == 540)
    assert(restored.blocks(on: today).map(\.columnCount) == [2, 2])
    try store.write(plan, today: today.adding(1))
    let newPlan = try Backups.recover(store.calendar)
    let rotated = try Backups.recover(store.previous)
    for snapshot in [newPlan, rotated] {
        assert(!snapshot.entries.contains { $0.day == today.adding(-14) })
        assert(snapshot.entries.contains(pending) && snapshot.entries.contains(edit))
    }
    let unrelated = Backups(folder: root.appending(path: "Unrelated"))
    try unrelated.write(Plan(), today: today)
    Checks.rejects { try store.copy(to: unrelated) }
    try Data("invalid".utf8).write(to: external.calendar)
    if (try? Backups.recover(external.calendar)) != nil { fatalError("Damaged backup accepted") }
    if (try? store.copy(to: external)) != nil { fatalError("Overwrote damaged backup") }

    // Version 1 snapshots contain the calendar even without the old journal.
    let old = try legacyPlan(recovered, version: 3, finished: [recovered.entries[0].id])
    var snapshot = try JSONSerialization.jsonObject(with: original) as! [String: Any]
    snapshot["version"] = 1
    snapshot.removeValue(forKey: "series")
    snapshot["calendar"] = old
    snapshot["length"] = 123
    snapshot["digest"] = "YWJj"
    let legacy = try JSONSerialization.data(withJSONObject: snapshot)
    try legacy.write(to: store.calendar)
    try legacy.write(to: external.calendar)
    let imported = try Backups.recover(store.calendar)
    assert(imported == recovered)
    let marker = Data("archived text".utf8)
    try marker.write(to: journal)
    try store.write(imported, today: today)
    try store.copy(to: external)
    let preserved = try Data(contentsOf: journal)
    assert(preserved == marker)
    assert(!FileManager.default.fileExists(atPath: external.folder.appending(path: "Achievements.jsonl").path))
    let current = try String(contentsOf: external.calendar, encoding: .utf8)
    assert(!current.contains("achievement") && !current.contains("Sample result"))
    print("Passed rolling windows, unscheduled tasks, mirroring, recovery, upgrades and corruption checks.")
}
