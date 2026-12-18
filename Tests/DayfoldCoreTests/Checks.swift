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
        plan.delete(c.id)
        assert(plan.log.count == 1)
        try Data("damaged".utf8).write(to: url)
        if (try? Plan.load(from: url)) != nil { fatalError("Must not accept broken data") }
        try checkBackups(at: dir, on: date)
        print("Passed date, placement, conflict, category, achievement, weekly totals and storage checks.")
    }
}
