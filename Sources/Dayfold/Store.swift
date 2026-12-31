import SwiftUI
import DayfoldCore

enum SectionTab: String, CaseIterable {
    case planner = "Planner", weekly = "Weekly review", priorities = "Priorities"
    var symbol: String {
        switch self {
        case .planner: "calendar"
        case .weekly: "chart.bar"
        case .priorities: "star"
        }
    }
}

enum Sheet: Identifiable {
    case task(Entry)
    case priority(DayPriority)
    case categories, backups
    var id: String {
        switch self {
        case let .task(e): e.id.uuidString
        case let .priority(priority): priority.id.uuidString
        case .categories: "categories"
        case .backups: "backups"
        }
    }
}

enum TaskFilter {
    case today, allDates
}

final class Store: ObservableObject {
    @Published private(set) var plan: Plan
    @Published var focus: Day
    @Published var tab: SectionTab = .planner
    @Published var singleDay = false
    @Published var modal: Sheet?
    @Published var message: String?
    @Published var now: Date
    @Published var taskFilter: TaskFilter = .allDates
    @Published var scrollRequest = 0
    @Published var landing: Entry?
    var gridBounds = CGRect.zero
    var viewport = CGRect.zero
    var taskBounds = CGRect.zero
    private let file: URL?
    private(set) var loadFailed = false
    @Published var backupIssue: String?
    @Published var lastBackup: Date?
    @Published var secondFolder: URL?
    var backups: Backups? {
        file.map { Backups(folder: $0.deletingLastPathComponent().appending(path: "Backups")) }
    }
    private let secondKey = "dayfold.backup.second"
    private var lastAttempt: Day?

    static var dataFile: URL {
        URL.applicationSupportDirectory.appending(path: "Dayfold/plan.json")
    }

    init(file: URL? = Store.dataFile, initial: Plan = Plan(), date: Date = Date()) {
        self.file = file
        self.focus = Day(date)
        self.now = date
        plan = initial
        if let file {
            secondFolder = UserDefaults.standard.url(forKey: secondKey)
            do {
                if !FileManager.default.fileExists(atPath: file.path), backups?.exists == true {
                    throw PlanError("Your planner file is missing.")
                }
                plan = try Plan.load(from: file)
                if !FileManager.default.fileExists(atPath: file.path) { try plan.write(to: file) }
                backUp()
            } catch {
                loadFailed = true
                message = "Couldn’t read the data in Application Support/Dayfold. Changes are disabled to protect your file. Open File → Backups to recover your data.\n\n\(error.localizedDescription)"
            }
        }
    }

    func update(_ change: (inout Plan) throws -> Void) throws {
        if loadFailed { throw PlanError("Your planner could not be loaded. Reopen Dayfold after checking your data file.") }
        var copy = plan
        try change(&copy)
        if let file { try copy.write(to: file) }
        plan = copy
        backUp()
    }

    func tick() {
        now = Date()
        if lastAttempt != today { backUp() }
    }

    func selectSecond(_ url: URL?) {
        secondFolder = url
        if let url { UserDefaults.standard.set(url, forKey: secondKey) }
        else { UserDefaults.standard.removeObject(forKey: secondKey) }
        backUp()
    }

    func backUp() {
        guard let backups, !loadFailed else { return }
        lastAttempt = today
        do {
            try backups.write(plan, today: today)
            lastBackup = backups.savedAt
            if let secondFolder {
                guard FileManager.default.fileExists(atPath: secondFolder.deletingLastPathComponent().path) else {
                    throw PlanError("The second location is unavailable. Reconnect it and try again.")
                }
                try backups.copy(to: Backups(folder: secondFolder))
            }
            backupIssue = nil
        } catch {
            backupIssue = error.localizedDescription
        }
    }

    func restore(_ recovered: Plan) throws {
        guard let file else { return }
        let merged = loadFailed ? recovered : try plan.addingMissing(from: recovered)
        if loadFailed && FileManager.default.fileExists(atPath: file.path) {
            let original = file.deletingLastPathComponent().appending(path: "Unreadable-\(UUID().uuidString).json")
            try FileManager.default.copyItem(at: file, to: original)
        }
        try merged.write(to: file)
        plan = merged
        loadFailed = false
        backUp()
    }

    // Offer a neutral category without modifying an existing plan on launch or Cancel.
    private var uncategorized = DayfoldCore.Category("Uncategorized", .slate)
    var taskCategories: [DayfoldCore.Category] {
        let groups = plan.categories
        let match = groups.first { $0.name.localizedCaseInsensitiveCompare(uncategorized.name) == .orderedSame }
        let first = match ?? uncategorized
        return [first] + groups.filter { $0.id != first.id }
    }

    var pending: [Entry] {
        let currentDay = today
        return plan.entries.filter { $0.isPending && (taskFilter == .allDates || $0.day == currentDay) }
            .sorted { lhs, rhs in
                switch (lhs.day, rhs.day) {
                case let (a?, b?): return a < b
                case (nil, .some): return true
                default: return false
                }
            }
    }

    func add(on day: Day? = nil, at start: Int? = nil, minutes: Int = 60) {
        modal = .task(Entry("", category: taskCategories[0].id, day: day,
                            start: start, minutes: min(minutes, 1440 - (start ?? 0))))
    }

    func addPriority(on day: Day? = nil) {
        modal = .priority(DayPriority("", from: day ?? today))
    }

    func saveTask(_ item: Entry) throws {
        let previous = plan.entries.first { $0.id == item.id }
        let addCategory = item.categoryID == uncategorized.id
        try update { plan in
            if addCategory { try plan.saveCategory(uncategorized) }
            try plan.save(item)
        }
        // The saved category can now be renamed independently of the default choice.
        if addCategory { uncategorized = DayfoldCore.Category("Uncategorized", .slate) }
        // Only a new or explicitly moved calendar block should navigate the planner.
        if let day = item.scheduledDay, day != previous?.scheduledDay {
            focus = day
        }
        if previous == nil { tab = .planner }
    }

    var days: [Day] { singleDay ? [focus] : focus.week }

    func move(_ item: Entry, to day: Day, at minute: Int?) {
        do {
            try saveTask(item.placement(on: day, at: minute))
        } catch { message = error.localizedDescription }
    }

    var today: Day { Day(now) }

    var currentMinute: Int {
        let c = Day.calendar.dateComponents([.hour, .minute], from: now)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
