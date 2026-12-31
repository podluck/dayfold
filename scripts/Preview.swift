import SwiftUI
import DayfoldCore

// Standalone renderer for documentation. Only this in-memory plan can be captured.
@main
struct Preview {
    static func sample() throws -> Store {
        let date = Day.calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 11, minute: 40))!
        let week = Day(date).week
        var plan = Plan()
        func task(_ title: String, _ notes: String, _ group: Int, _ day: Int?, _ at: Int?, _ minutes: Int) throws {
            let item = Entry(title, notes: notes, category: plan.categories[group].id,
                             day: day.map { week[$0] }, start: at, minutes: minutes)
            try plan.save(item)
        }

        try task("River walk", "Explore a new path", 1, 0, 480, 60)
        try task("Cover design", "Pick a direction for the cover", 0, 0, 570, 120)
        try task("Italian", "Practise ordering lunch", 2, 0, 780, 75)
        try task("Grammar", "Review plurals", 2, 1, 525, 75)
        try task("Photo edits", "Shortlist six images", 0, 1, 630, 105)
        try task("Market", "Get vegetables for dinner", 3, 1, 810, 60)
        try task("Park loop", "Walk the full route", 1, 2, 450, 60)
        try task("Page layouts", "Draft three spreads", 0, 2, 540, 135)
        try task("Italian", "Listen to an interview", 2, 2, 570, 30)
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
        try plan.savePriority(DayPriority("Sketch one small detail from each walk.", from: week[0], through: week[4]))
        try plan.savePriority(DayPriority("Leave the afternoon free for reading.", from: week[2]))
        try plan.savePriority(DayPriority("Try a new route to the market.", from: week[6]))
        try plan.savePriority(DayPriority("Look for wildflowers on the way home.", from: week[0].adding(-7)))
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
            guard let image = rep.cgImage else { throw CocoaError(.fileWriteUnknown) }
            let data = try publicPreviewPNG(image)
            try data.write(to: dir.appending(path: name + ".png"))
        }
        try capture("week")
        store.tab = .weekly
        try capture("weekly")
        store.tab = .priorities
        try capture("priorities")
        store.tab = .planner
        store.singleDay = true
        try capture("day", 1020, 680)
        store.singleDay = false
        try capture("small", 1020, 680)
    }
}
