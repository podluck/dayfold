import Foundation
import DayfoldCore

@main
struct Checks {
    static func rejects(_ work: () throws -> Void) {
        do { try work(); fatalError("Expected validation failure") }
        catch is PlanError {}
        catch { fatalError("Unexpected error \(error)") }
    }

    static func main() throws {
        var plan = Plan()
        let category = plan.categories[0].id
        let date = Day(Day.calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!)
        try checkStartNow(on: date)
        assert(date.monday.day == 29 && date.monday.month == 12 && date.monday.year == 2025)
        assert(date.week.last!.day == 4 && date.monthGrid.count == 42)
        assert(Entry.snapped(7) == 0 && Entry.snapped(8) == 15 && Entry.snapped(1440) == 1425)
        var a = Entry("  A  ", notes: "One", category: category, day: date)
        try plan.save(a)
        assert(plan.entries[0].title == "A" && Totals(plan.entries).planned == 0)
        a = a.placement(on: date, at: 540)
        try plan.save(a)
        assert(plan.entries.count == 1 && Totals(plan.entries).planned == 60)
        let b = Entry("B", notes: "Two", category: category, day: date, start: 600, minutes: 45)
        try plan.save(b)
        try plan.save(a.placement(on: date, at: 555))
        assert(Totals(plan.entries).calendarMinutes == 90 && Totals(plan.entries).planned == 105)
        try plan.save(a)
        rejects { try plan.save(a.placement(on: date, at: 551)) }
        rejects { try plan.save(a.placement(on: date, at: 1425)) }
        rejects { try plan.save(Entry("   ", category: category, day: date)) }
        assert(plan.entries[0].start == 540)
        let c = Entry("C", notes: "Three", category: plan.categories[1].id, day: date.adding(3))
        try plan.save(c)
        try plan.save(Entry("Next week", notes: "Four", category: category, day: date.adding(4), start: 540))
        assert(plan.week(containing: date).count == 2)
        let totals = Totals(plan.week(containing: date))
        assert(totals.planned == 105 && totals.count == 2)
        assert(Totals(plan.week(containing: date).filter { $0.categoryID == category }).planned == 105)
        assert(Totals([c]).count == 0)
        try plan.save(b.placement(on: date, at: nil))
        assert(Totals(plan.week(containing: date)).planned == 60)
        var renamed = plan.categories[0]
        renamed.name = "Art"
        try plan.saveCategory(renamed)
        assert(plan.category(a.categoryID).name == "Art")
        rejects { try plan.deleteCategory(category) }
        rejects { try plan.saveCategory(DayfoldCore.Category("ART", .teal)) }
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let url = dir.appending(path: "plan.json")
        defer { try? FileManager.default.removeItem(at: dir) }
        try plan.write(to: url)
        let recovered = try Plan.load(from: url)
        assert(plan == recovered)
        // Simulate v1 data with a pending list task, calendar blocks and results.
        let old = try legacyPlan(plan, version: 1, finished: [a.id, c.id])
        let source = try JSONSerialization.data(withJSONObject: old)
        try source.write(to: url)
        var upgraded = try Plan.load(from: url)
        let archive = dir.appending(path: "plan.before-1.2.json")
        let archived = try Data(contentsOf: archive)
        assert(archived == source)
        let same = try Plan.load(from: url)
        assert(upgraded == same && same.version == 4)
        let pending = upgraded.entries.first { $0.id == b.id }!
        assert(pending.day == nil && pending.previousListDay == date)
        assert(!upgraded.entries.contains { $0.id == c.id })
        assert(upgraded.entries.first?.notes == "One")
        assert(Totals(upgraded.week(containing: date)).planned == 60)
        assert(upgraded.entries.filter { !$0.isPending } == plan.entries.filter { !$0.isPending })
        let undated = Entry("Inbox", notes: "Make a start", category: category)
        try upgraded.save(undated)
        rejects { try upgraded.save(Entry("Block", notes: "Invalid", category: category, start: 540)) }
        try upgraded.write(to: url)
        let saved = try String(contentsOf: url, encoding: .utf8)
        assert(!saved.contains("achievement") && !saved.contains("goal"))
        let retained = try Data(contentsOf: archive)
        assert(retained == source)
        let roundTrip = try Plan.load(from: url)
        assert(roundTrip == upgraded && roundTrip.entries.contains(undated))
        try upgraded.save(pending.placement(on: date, at: nil))
        let dated = upgraded.entries.first { $0.id == b.id }!
        assert(dated.day == date && dated.previousListDay == nil)
        try upgraded.write(to: url)
        let savedDates = try Plan.load(from: url)
        assert(savedDates == upgraded)
        plan.delete(c.id)
        assert(!plan.entries.contains { $0.id == c.id })
        try Data("damaged".utf8).write(to: url)
        if (try? Plan.load(from: url)) != nil { fatalError("Must not accept broken data") }
        try checkBackups(at: dir, on: date)
        try checkOverlaps(at: dir, on: date)
        try checkPriorities(at: dir, on: date)
        print("Passed date, placement, category, legacy migration, weekly totals and storage checks.")
    }

    static func checkStartNow(on day: Day) throws {
        var plan = Plan()
        let category = plan.categories[0].id
        let original = Entry("Practice", notes: "Scales", category: category, minutes: 45)
        func instant(_ hour: Int, _ minute: Int) -> Date {
            Day.calendar.date(bySettingHour: hour, minute: minute, second: 59, of: day.date)!
        }
        for (hour, minute, expected) in [(0, 0, 0), (0, 14, 0), (8, 15, 495), (8, 29, 495),
                                         (8, 30, 510), (8, 44, 510), (10, 52, 645), (23, 59, 1425)] {
            var task = original
            task.startNow(at: instant(hour, minute))
            assert(task == original.placement(on: day, at: expected))
        }
        var future = original.placement(on: day.adding(1), at: 540)
        let unchanged = future
        future.startNow(at: instant(12, 7))
        assert(future == unchanged)

        var dated = original.placement(on: day, at: nil)
        dated.startNow(at: instant(12, 7))
        try plan.save(dated)
        assert(plan.entries[0].start == 720)
        var overlapping = Entry("Read", category: category)
        overlapping.startNow(at: instant(12, 35))
        try plan.save(overlapping)
        assert(Totals(plan.entries).calendarMinutes == 90 && Totals(plan.entries).planned == 105)
        plan.delete(overlapping.id)
        dated.startNow(at: instant(23, 59))
        rejects { try plan.save(dated) }
        dated.minutes = 15
        try plan.save(dated)
        assert(plan.entries.count == 1 && plan.entries[0].start == 1425)
        print("Passed current quarter-hour, date, duration, shared slots and midnight checks.")
    }
}

// Build old-format files with fictional results for migration tests only.
func legacyPlan(_ plan: Plan, version: Int, finished: Set<UUID> = []) throws -> [String: Any] {
    var data = try JSONSerialization.jsonObject(with: JSONEncoder().encode(plan)) as! [String: Any]
    data["version"] = version
    if version < 3 { data.removeValue(forKey: "priorities") }
    var entries = data["entries"] as! [[String: Any]]
    for index in entries.indices {
        entries[index]["goal"] = entries[index].removeValue(forKey: "notes")
        if finished.contains(plan.entries[index].id) {
            entries[index]["achievement"] = ["minutes": 23, "result": "Sample result", "logged": 123.0]
        }
    }
    data["entries"] = entries
    return data
}
