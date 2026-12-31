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
        var first = Entry("Prepare sketch", notes: "Draw a draft", category: plan.categories[0].id, day: prior)
        let next = Entry("Read", notes: "Finish chapter", category: plan.categories[1].id, day: prior)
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
        assert(store.taskFilter == .allDates)
        store.singleDay = true
        first.title = "Revise sketch"
        first.notes = "Complete draft"
        first.minutes = 45
        try store.saveTask(first)
        assert(store.days == [monday] && store.pending.first == first)
        store.taskFilter = .today
        assert(store.pending.isEmpty)
        store.focus = prior
        assert(store.taskFilter == .today && store.pending.isEmpty)
        store.taskFilter = .allDates
        assert(store.pending == [first, next])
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
        assert(store.message == nil && store.pending.isEmpty && store.focus == target)
        let pair = store.plan.blocks(on: target)
        assert(pair.map(\.column) == [0, 1] && pair.map(\.start) == [540, 540])
        store.add(on: target, at: edit.start, minutes: edit.minutes)
        guard case .task(let draft) = store.modal else { fatalError("Missing simultaneous task") }
        assert(draft.id != edit.id && draft.title.isEmpty && draft.scheduledDay == target)
        assert(draft.start == edit.start && draft.minutes == edit.minutes)
        store.modal = nil
        store.focus = target.adding(1)
        store.move(edit, to: target, at: nil)
        assert(store.pending == [edit.placement(on: target, at: nil)])
        assert(store.plan.blocks(on: target).first?.columnCount == 1)
        store.move(store.plan.entries.first { $0.id == next.id }!, to: target, at: nil)
        assert(store.focus == target.adding(1) && store.pending.count == 2)

        assert(SectionTab.allCases == [.planner, .weekly, .priorities])
        assert(store.plan.week(containing: prior).isEmpty)
        // An uncategorized draft should not add a group until it is saved.
        let count = store.plan.categories.count
        store.add()
        guard case .task(var inbox) = store.modal else { fatalError("Missing new task") }
        assert(inbox.isPending && store.taskCategories.first?.name == "Uncategorized")
        assert(store.plan.categories.count == count)
        inbox.title = "Read a poem"
        assert(inbox.notes.isEmpty)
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
        try checkTodayFilter(now)
        try checkPriorityDrafts(now)
        print("Passed cross-week edits, date filtering, scheduling, title-only tasks and category checks.")
    }

    static func checkPriorityDrafts(_ now: Date) throws {
        let store = Store(file: nil, date: now)
        let target = store.today.adding(9)
        store.focus = target
        store.addPriority()
        guard case .priority(let draft) = store.modal else { fatalError("Missing new priority") }
        assert(draft.start == store.today && draft.dayCount == 1 && draft.text.isEmpty)
        store.modal = nil
        assert(store.plan.priorities.isEmpty)
        store.addPriority(on: target)
        guard case .priority(var item) = store.modal else { fatalError("Missing dated priority") }
        assert(item.start == target && item.end == target)
        item.text = "Review the first sketch"
        try store.update { try $0.savePriority(item) }
        assert(store.focus == target && store.tab == .planner)
        assert(store.pending.isEmpty && store.plan.priorities(on: target) == [item])
        store.now = target.date
        assert(store.plan.priorities(on: store.today) == [item])
        store.now = target.adding(1).date
        assert(store.plan.priorities(on: store.today).isEmpty && store.plan.priorities == [item])
    }

    static func checkTodayFilter(_ now: Date) throws {
        let store = Store(file: nil, date: now)
        let today = store.today
        let tomorrow = today.adding(1)
        let category = store.plan.categories[0].id
        let inbox = Entry("Inbox", category: category)
        let block = Entry("Block", category: category, day: today, start: 540)
        let later = Entry("Tomorrow", category: category, day: tomorrow)
        let current = Entry("Today", category: category, day: today)
        for item in [inbox, block, later] { try store.saveTask(item) }
        store.focus = today.adding(-7)
        store.taskFilter = .today
        assert(store.pending.isEmpty && store.focus == today.adding(-7))
        try store.saveTask(current)
        assert(store.pending == [current] && store.focus == today.adding(-7))
        store.focus = tomorrow
        assert(store.taskFilter == .today && store.pending == [current])
        store.focus = today
        assert(store.taskFilter == .today && store.pending == [current])
        store.now = tomorrow.date
        assert(store.pending == [later] && store.focus == today)
        store.taskFilter = .allDates
        assert(store.pending == [inbox, current, later])
        store.focus = tomorrow.adding(1)
        assert(store.taskFilter == .allDates && store.pending == [inbox, current, later])
        store.now = store.focus.date
        assert(store.taskFilter == .allDates && store.pending == [inbox, current, later])
        store.taskFilter = .today
        store.focus = today.adding(-14)
        assert(store.taskFilter == .today && store.pending.isEmpty)
    }

    static func checkDateFilter(_ now: Date) throws {
        let store = Store(file: nil, date: now)
        let today = store.today
        store.taskFilter = .today
        store.add()
        guard case .task(var draft) = store.modal else { fatalError("Missing new task") }
        assert(draft.day == nil && draft.start == nil)
        draft.title = "Plant herbs"
        draft.notes = "Fill the window box"
        try store.saveTask(draft)
        assert(store.taskFilter == .today && store.pending.isEmpty)
        assert(store.plan.week(containing: today).isEmpty)
        store.taskFilter = .allDates
        assert(store.pending == [draft])
        draft.day = today
        try store.saveTask(draft)
        store.taskFilter = .today
        assert(store.pending == [draft] && draft.scheduledDay == nil)
        assert(Totals(store.plan.week(containing: today)).planned == 0)
        draft.day = today.adding(1)
        try store.saveTask(draft)
        assert(store.focus == today && store.taskFilter == .today && store.pending.isEmpty)
        store.focus = today.adding(1)
        assert(store.taskFilter == .today && store.pending.isEmpty)
        store.taskFilter = .allDates
        assert(store.pending == [draft])
        draft.start = 510
        try store.saveTask(draft)
        assert(store.pending.isEmpty && store.plan.entries.first?.scheduledDay == store.focus)
        store.taskFilter = .today
        draft.clearDate()
        try store.saveTask(draft)
        assert(draft.day == nil && draft.start == nil && store.pending.isEmpty)
        store.taskFilter = .allDates
        assert(store.pending == [draft])
        store.add(on: today, at: 540)
        guard case .task(let block) = store.modal else { fatalError("Missing block") }
        assert(block.day == today && block.start == 540)
    }
}
