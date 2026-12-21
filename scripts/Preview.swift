import SwiftUI
import DayfoldCore

// Standalone renderer for documentation. Only this in-memory plan can be captured.
@main
struct Preview {
    static func sample() throws -> Store {
        let date = Day.calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 11, minute: 40))!
        let week = Day(date).week
        var plan = Plan()
        func task(_ title: String, _ goal: String, _ group: Int, _ day: Int?, _ at: Int?, _ minutes: Int, _ result: String? = nil, _ spent: Int? = nil) throws {
            var item = Entry(title, goal: goal, category: plan.categories[group].id,
                             day: day.map { week[$0] }, start: at, minutes: minutes)
            if let result, let day {
                item.achievement = Achievement(result: result, minutes: spent ?? minutes,
                                               logged: week[day].date.addingTimeInterval(Double(at ?? 0) * 60))
            }
            try plan.save(item)
        }

        try task("River walk", "Explore a new path", 1, 0, 480, 60, "Found a quiet route by the old bridge.", 45)
        try task("Cover design", "Pick a direction for the cover", 0, 0, 570, 120, "Chose a two-colour cover and sent the first proof.", 105)
        try task("Italian", "Practise ordering lunch", 2, 0, 780, 75, "Learned how to ask for a table by the window.")
        try task("Grammar", "Review plurals", 2, 1, 525, 75, "Wrote ten sentences using irregular plurals.", 65)
        try task("Photo edits", "Shortlist six images", 0, 1, 630, 105, "Selected six photographs for the summer issue.", 110)
        try task("Market", "Get vegetables for dinner", 3, 1, 810, 60, "Picked up the ingredients for minestrone.")
        try task("Park loop", "Walk the full route", 1, 2, 450, 60, "Walked the full loop before breakfast.", 50)
        try task("Page layouts", "Draft three spreads", 0, 2, 540, 135, "Completed the opening spread and two alternates.", 125)
        try task("Piano", "Play the last eight bars", 3, 2, 750, 60)
        try task("Reading", "Read the last chapter", 2, 2, 855, 90)
        try task("Print proofs", "Review the colour samples", 0, 3, 510, 120)
        try task("Long walk", "Reach the lighthouse", 1, 3, 690, 90)
        try task("Writing", "Finish the introduction", 0, 3, 840, 105)
        try task("Italian", "Learn five expressions", 2, 4, 480, 75)
        try task("Typesetting", "Set captions on proofs", 0, 4, 600, 135)
        try task("Cycle ride", "Visit the orchard", 1, 4, 795, 75)
        try task("Baking", "Try a sourdough recipe", 3, 5, 570, 105)
        try task("Garden", "Plant fresh herbs", 1, 5, 810, 105)
        try task("Trail walk", "Take the forest route", 1, 6, 525, 120)
        try task("Sketchbook", "Draw two street scenes", 3, 6, 750, 90)
        try task("Review captions", "Finish the picture credits", 0, nil, nil, 45)
        try task("Vocabulary cards", "Add twenty new words", 2, nil, nil, 30)
        try task("Pick up film", "Collect the new prints", 3, nil, nil, 30)
        try task("Evening ride", "Cycle the canal path", 1, 2, nil, 60)
        return Store(file: nil, initial: plan, date: date)
    }

    @MainActor static func main() throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
        app.appearance = NSAppearance(named: .aqua)
        let dir = URL(fileURLWithPath: ".impeccable/review", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = try sample()
        let root = Root().environmentObject(store)
        let view = NSHostingView(rootView: root)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 840),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = view
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        window.orderFrontRegardless()
        func capture(_ name: String, _ w: Int = 1280, _ h: Int = 840) throws {
            window.setContentSize(NSSize(width: w, height: h))
            RunLoop.main.run(until: Date().addingTimeInterval(0.55))
            view.layoutSubtreeIfNeeded()
            let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: rep)
            let data = rep.representation(using: .png, properties: [:])!
            try data.write(to: dir.appending(path: name + ".png"))
        }
        try capture("week")
        store.tab = .weekly
        try capture("weekly")
        store.tab = .log
        try capture("log")
        store.tab = .planner
        store.singleDay = true
        try capture("day", 1020, 680)
        store.singleDay = false
        try capture("small", 1020, 680)
    }
}
