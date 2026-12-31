import Foundation
import DayfoldCore

func checkPriorities(at root: URL, on today: Day) throws {
    let url = root.appending(path: "priorities.json")
    let backups = Backups(folder: root.appending(path: "PriorityBackups"))
    var plan = Plan()
    let task = Entry("Lunch", notes: "Try a recipe", category: plan.categories[0].id,
                     day: today, start: 720, minutes: 45)
    try plan.save(task)
    // Load the format written by 1.0.2 with no priorities field.
    let old = try legacyPlan(plan, version: 2)
    try JSONSerialization.data(withJSONObject: old).write(to: url)
    plan = try Plan.load(from: url)
    assert(plan.priorities.isEmpty && plan.entries == [task])
    assert(!FileManager.default.fileExists(atPath: root.appending(path: "priorities.before-1.2.json").path))
    try backups.write(plan, today: today)

    let single = DayPriority("Walk to the market.", from: today)
    var fortnight = DayPriority("  Practise every morning.\nStart slowly.  ",
                                from: today.adding(-1), through: today.adding(12))
    assert(single.dayCount == 1 && fortnight.dayCount == 14)
    try plan.savePriority(single)
    try plan.savePriority(fortnight)
    assert(plan.version == 4 && plan.priorities.count == 2)
    assert(plan.priorities.last?.text == "Practise every morning.\nStart slowly.")
    assert(plan.priorities(on: today).count == 2)
    for offset in -2...13 {
        let day = today.adding(offset)
        assert(single.includes(day) == (offset == 0))
        assert(fortnight.includes(day) == (-1...12).contains(offset))
    }
    assert(plan.week(containing: today) == [task])
    assert(Totals(plan.week(containing: today)).planned == 45)
    // A 1.1 planner can contain priorities alongside both kinds of finished tasks.
    var earlierPlan = plan
    let oldListItem = Entry("Journal", notes: "One page", category: task.categoryID, day: today)
    try earlierPlan.save(oldListItem)
    let legacy = try legacyPlan(earlierPlan, version: 3, finished: [task.id, oldListItem.id])
    let source = try JSONSerialization.data(withJSONObject: legacy)
    try source.write(to: url)
    let migrated = try Plan.load(from: url)
    assert(migrated == plan)
    var changed = migrated
    try changed.save(task.placement(on: today, at: nil))
    assert(changed.entries.first?.isPending == true && changed.week(containing: today).isEmpty)
    let archive = try Data(contentsOf: root.appending(path: "priorities.before-1.2.json"))
    assert(archive == source)
    Checks.rejects { try plan.savePriority(DayPriority(" \n ", from: today)) }
    Checks.rejects { try plan.savePriority(DayPriority("Invalid", from: today, through: today.adding(-1))) }
    try plan.write(to: url)
    let roundTrip = try Plan.load(from: url)
    assert(roundTrip == plan)

    // Preserve the full interval when either boundary touches the rolling window.
    let spanning = DayPriority("Sketch outdoors.", from: today.adding(-40), through: today.adding(40))
    let boundary = DayPriority("Return books.", from: today.adding(14))
    let oldBoundary = DayPriority("Review notes.", from: today.adding(-14))
    let later = DayPriority("Keep for later.", from: today.adding(15))
    let earlier = DayPriority("Expired.", from: today.adding(-15))
    for item in [spanning, boundary, oldBoundary, later, earlier] { try plan.savePriority(item) }
    try backups.write(plan, today: today)
    let recovered = try Backups.recover(backups.calendar)
    assert(recovered.priorities.count == 5)
    assert(recovered.priorities.contains(spanning) && recovered.priorities.contains(boundary))
    assert(recovered.priorities.contains(oldBoundary))
    assert(!recovered.priorities.contains(earlier) && !recovered.priorities.contains(later))
    assert(plan.priorities.count == 7)
    fortnight.moveStart(to: today.adding(90))
    assert(fortnight.dayCount == 14 && fortnight.end == today.adding(103))
    fortnight.text = "Updated reminder"
    try plan.savePriority(fortnight)
    plan.deletePriority(single.id)
    try backups.write(plan, today: today)
    let previous = try Backups.recover(backups.previous)
    assert(previous.priorities == recovered.priorities)
    let merged = try plan.addingMissing(from: previous)
    assert(merged.priorities.count == 7 && merged.priorities.contains(fortnight))
    assert(merged.priorities.contains(single) && merged.entries == [task])
    var prioritiesOnly = Plan()
    try prioritiesOnly.savePriority(fortnight)
    let restored = try prioritiesOnly.addingMissing(from: recovered)
    assert(restored.priorities.contains(fortnight) && restored.entries.count == 1)

    var invalid = try JSONSerialization.jsonObject(with: JSONEncoder().encode(plan)) as! [String: Any]
    var list = invalid["priorities"] as! [[String: Any]]
    list[0]["text"] = " "
    invalid["priorities"] = list
    try JSONSerialization.data(withJSONObject: invalid).write(to: url)
    Checks.rejects { _ = try Plan.load(from: url) }
    print("Passed priority dates, overlaps, editing, upgrades, backup boundaries and restore checks.")
}
