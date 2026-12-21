import Foundation
import DayfoldCore

@main
struct StoreChecks {
    static func main() throws {
        // Monday after a year boundary. Both list tasks belong to the previous week.
        let now = Day.calendar.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: 12))!
        let monday = Day(now)
        let prior = monday.adding(-7)
        var plan = Plan()
        var first = Entry("Prepare sketch", goal: "Draw a draft", category: plan.categories[0].id, day: prior)
        let next = Entry("Read", goal: "Finish chapter", category: plan.categories[1].id, day: prior)
        try plan.save(first)
        try plan.save(next)
        let store = Store(file: nil, initial: plan, date: now)
        let originalWeek = store.days
        assert(store.pending == [first, next])

        first.categoryID = plan.categories[2].id
        try store.saveTask(first)
        assert(store.focus == monday && store.days == originalWeek)
        assert(store.pending == [first, next] && first.scheduledDay == nil)
        assert(store.plan.week(containing: monday).isEmpty)
        assert(store.showAll)
        store.singleDay = true
        first.title = "Revise sketch"
        first.goal = "Complete draft"
        first.minutes = 45
        try store.saveTask(first)
        assert(store.days == [monday] && store.pending.first == first)
        store.showAll = false
        assert(store.pending.isEmpty)
        store.focus = prior
        assert(store.pending == [first, next])
        store.showAll = true
        store.focus = monday
        store.singleDay = false

        // Giving a task a real slot is a deliberate navigation action.
        let target = monday.adding(8)
        store.move(first, to: target, at: 540)
        assert(store.focus == target && store.pending == [next])
        assert(store.plan.entries.first?.scheduledDay == target)
        let block = store.plan.entries[0]
        store.focus = target.adding(1)
        var edit = block
        edit.categoryID = plan.categories[1].id
        try store.saveTask(edit)
        assert(store.focus == target.adding(1))
        store.move(next, to: target, at: 540)
        assert(store.message != nil && store.pending == [next])
        assert(store.focus == target.adding(1))
        store.move(edit, to: target, at: nil)
        assert(store.focus == target.adding(1) && store.pending.count == 2)

        // Editing or reopening an older result doesn't reset the week.
        var done = next
        done.achievement = Achievement(result: "Finished", minutes: 38, logged: now)
        try store.saveTask(done)
        store.tab = .log
        done.categoryID = plan.categories[2].id
        try store.saveTask(done)
        assert(store.tab == .log && store.focus == target.adding(1))
        assert(Totals(store.plan.week(containing: prior)).completed == 38)
        done.achievement = nil
        try store.saveTask(done, reopening: true)
        assert(store.focus == target.adding(1) && store.tab == .planner)

        // An uncategorized draft should not add a group until it is saved.
        let count = store.plan.categories.count
        store.add()
        guard case .task(var inbox, _) = store.modal else { fatalError("Missing new task") }
        assert(inbox.isPending && store.taskCategories.first?.name == "Uncategorized")
        assert(store.plan.categories.count == count)
        inbox.title = "Read a poem"
        inbox.goal = "Choose one line"
        try store.saveTask(inbox)
        assert(store.plan.categories.count == count + 1)
        assert(store.plan.category(inbox.categoryID).name == "Uncategorized")
        assert(store.taskCategories.count == count + 1)
        var renamed = store.plan.category(inbox.categoryID)
        renamed.name = "Poetry"
        try store.update { try $0.saveCategory(renamed) }
        assert(store.taskCategories.first?.id != inbox.categoryID)
        assert(store.taskCategories.contains(renamed))
        try checkDateFilter(now)
        print("Passed cross-week edits, date filtering, scheduling, completion and category checks.")
    }

    static func checkDateFilter(_ now: Date) throws {
        let store = Store(file: nil, date: now)
        let today = store.today
        store.showAll = false
        store.add()
        guard case .task(var draft, _) = store.modal else { fatalError("Missing new task") }
        assert(draft.day == nil && draft.start == nil)
        draft.title = "Plant herbs"
        draft.goal = "Fill the window box"
        try store.saveTask(draft)
        assert(!store.showAll && store.pending.isEmpty)
        assert(store.plan.week(containing: today).isEmpty)
        store.showAll = true
        assert(store.pending == [draft])
        draft.finish(result: "Ready", minutes: 45, on: today)
        draft.finish(result: "Updated", minutes: 50, on: today)
        draft.reopen()
        assert(draft.isPending && draft.day == nil)
        draft.day = today
        draft.finish(result: "Ready", minutes: 45, on: today.adding(1))
        assert(draft.day == today.adding(1))
        draft.reopen()
        assert(draft.day == today)
        try store.saveTask(draft)
        store.showAll = false
        assert(store.pending == [draft] && draft.scheduledDay == nil)
        assert(Totals(store.plan.week(containing: today)).planned == 0)
        draft.day = today.adding(1)
        try store.saveTask(draft)
        assert(store.focus == today && !store.showAll && store.pending.isEmpty)
        store.focus = today.adding(1)
        assert(store.pending == [draft])
        draft.start = 510
        try store.saveTask(draft)
        assert(store.pending.isEmpty && store.plan.entries.first?.scheduledDay == store.focus)
        draft.clearDate()
        try store.saveTask(draft)
        assert(draft.day == nil && draft.start == nil && store.pending.isEmpty)
        store.showAll = true
        assert(store.pending == [draft])
        store.add(on: today, at: 540)
        guard case .task(let block, _) = store.modal else { fatalError("Missing block") }
        assert(block.day == today && block.start == 540)
    }
}
