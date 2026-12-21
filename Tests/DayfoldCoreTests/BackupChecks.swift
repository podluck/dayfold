import Foundation
import DayfoldCore

func checkBackups(at root: URL, on today: Day) throws {
    let store = Backups(folder: root.appending(path: "Local"))
    let external = Backups(folder: root.appending(path: "Other"))
    var plan = Plan()
    let group = plan.categories[0].id
    for offset in [-15, -14, 0, 14, 15] {
        try plan.save(Entry("Block \(offset)", goal: "Test boundaries", category: group,
                            day: today.adding(offset), start: 540))
    }
    let pending = Entry("Inbox", goal: "Always keep", category: group, day: today.adding(-90))
    try plan.save(pending)
    let undated = Entry("Read later", goal: "Choose an essay", category: group)
    try plan.save(undated)
    var finished = Entry("Finished", goal: "Keep result", category: group, day: today.adding(-90), start: 600)
    finished.achievement = Achievement(result: "Original", minutes: 32)
    try plan.save(finished)
    try store.write(plan, today: today)
    let original = try Data(contentsOf: store.journal)
    let recovered = try Backups.recover(store.calendar)
    assert(recovered.entries.count == 6 && recovered.entries.contains(undated))
    assert(Set(recovered.entries.compactMap { $0.start == nil ? nil : $0.day }) == Set([-14, 0, 14].map(today.adding)))
    assert(recovered.entries.contains(pending))
    assert(recovered.log.first?.start == nil)
    assert(recovered.log.first?.achievement?.result == "Original")
    try store.write(plan, today: today)
    let unchanged = try Data(contentsOf: store.journal)
    assert(unchanged == original)
    finished.achievement?.result = "Revision"
    try plan.save(finished)
    try store.write(plan, today: today)
    let changed = try Data(contentsOf: store.journal)
    assert(changed.starts(with: original) && changed.count > original.count)
    let prior = try Backups.recover(store.previous)
    assert(prior.log.first?.achievement?.result == "Original")
    try store.copy(to: external)
    let mirrored = try Backups.recover(external.calendar)
    assert(mirrored.log.first?.achievement?.result == "Revision")
    let logOnly = try Backups.recover(external.journal)
    assert(logOnly.entries.count == 1 && logOnly.log[0].achievement?.minutes == 32)
    var remaining = plan
    remaining.delete(pending.id)
    let merged = try remaining.addingMissing(from: recovered)
    assert(merged.entries.count == plan.entries.count)
    assert(merged.log.first?.achievement?.result == "Revision")
    plan.delete(finished.id)
    try store.write(plan, today: today.adding(1))
    let retired = try Data(contentsOf: store.journal)
    assert(retired.starts(with: changed))
    let newPlan = try Backups.recover(store.calendar)
    assert(newPlan.log.isEmpty && newPlan.entries.contains(pending))
    assert(!newPlan.entries.contains { $0.day == today.adding(-14) })
    let rotated = try Backups.recover(store.previous)
    assert(!rotated.entries.contains { $0.day == today.adding(-14) })
    assert(rotated.entries.contains(undated) && newPlan.entries.contains(undated))
    assert(rotated.log.first?.achievement?.result == "Revision")
    try Data("invalid".utf8).write(to: external.journal)
    if (try? Backups.recover(external.calendar)) != nil { fatalError("Mismatched archive accepted") }
    if (try? store.copy(to: external)) != nil { fatalError("Overwrote an unrelated history") }
    print("Passed rolling window, pending tasks, audit revisions, mirroring, recovery and corruption checks.")
}
