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
        assert(date.monday.day == 29 && date.monday.month == 12 && date.monday.year == 2025)
        assert(date.week.last!.day == 4 && date.monthGrid.count == 42)
        assert(Entry.snapped(7) == 0 && Entry.snapped(8) == 15 && Entry.snapped(1440) == 1425)
        var a = Entry("  A  ", goal: "One", category: category, day: date)
        try plan.save(a)
        assert(plan.entries[0].title == "A" && Totals(plan.entries).planned == 0)
        a = a.placement(on: date, at: 540)
        try plan.save(a)
        assert(plan.entries.count == 1 && Totals(plan.entries).planned == 60)
        let b = Entry("B", goal: "Two", category: category, day: date, start: 600, minutes: 45)
        try plan.save(b)
        rejects { try plan.save(a.placement(on: date, at: 555)) }
        rejects { try plan.save(a.placement(on: date, at: 1425)) }
        rejects { try plan.save(Entry("Invalid", category: category, day: date)) }
        assert(plan.entries[0].start == 540)
        a.achievement = Achievement(result: "   ", minutes: 50)
        rejects { try plan.save(a) }
        a.achievement = Achievement(result: "First result", minutes: 0)
        rejects { try plan.save(a) }
        a.achievement = Achievement(result: "First result", minutes: 50)
        try plan.save(a)
        var c = Entry("C", goal: "Three", category: plan.categories[1].id, day: date.adding(3))
        c.achievement = Achievement(result: "Second result", minutes: 20)
        try plan.save(c)
        try plan.save(Entry("Next week", goal: "Four", category: category, day: date.adding(4), start: 540))
        assert(plan.log.map(\.id) == [c.id, a.id])
        let totals = Totals(plan.week(containing: date))
        assert(totals.completed == 70 && totals.planned == 105 && totals.count == 2)
        assert(Totals(plan.week(containing: date).filter { $0.categoryID == category }).completed == 50)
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
        var old = try JSONSerialization.jsonObject(with: JSONEncoder().encode(plan)) as! [String: Any]
        old["version"] = 1
        try JSONSerialization.data(withJSONObject: old).write(to: url)
        var upgraded = try Plan.load(from: url)
        let pending = upgraded.entries.first { $0.id == b.id }!
        assert(pending.day == nil && pending.previousListDay == date)
        assert(upgraded.log == plan.log)
        assert(upgraded.entries.filter { !$0.isPending } == plan.entries.filter { !$0.isPending })
        let undated = Entry("Inbox", goal: "Make a start", category: category)
        try upgraded.save(undated)
        rejects { try upgraded.save(Entry("Block", goal: "Invalid", category: category, start: 540)) }
        var invalidLog = undated
        invalidLog.achievement = Achievement(result: "Test", minutes: 5)
        rejects { try upgraded.save(invalidLog) }
        try upgraded.write(to: url)
        let roundTrip = try Plan.load(from: url)
        assert(roundTrip == upgraded && roundTrip.entries.contains(undated))
        try upgraded.save(pending.placement(on: date, at: nil))
        let dated = upgraded.entries.first { $0.id == b.id }!
        assert(dated.day == date && dated.previousListDay == nil)
        try upgraded.write(to: url)
        let savedDates = try Plan.load(from: url)
        assert(savedDates == upgraded)
        plan.delete(c.id)
        assert(plan.log.count == 1)
        try Data("damaged".utf8).write(to: url)
        if (try? Plan.load(from: url)) != nil { fatalError("Must not accept broken data") }
        try checkBackups(at: dir, on: date)
        print("Passed date, placement, conflict, category, achievement, weekly totals and storage checks.")
    }
}
