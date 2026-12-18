import SwiftUI
import DayfoldCore

enum SectionTab: String, CaseIterable {
    case planner = "Planner", weekly = "Weekly review", log = "Achievements"
    var symbol: String {
        switch self {
        case .planner: "calendar"
        case .weekly: "chart.bar"
        case .log: "book.closed"
        }
    }
}

enum Sheet: Identifiable {
    case task(Entry, finish: Bool = false)
    case categories, backups
    var id: String {
        switch self {
        case let .task(e, _): e.id.uuidString
        case .categories: "categories"
        case .backups: "backups"
        }
    }
}

final class Store: ObservableObject {
    @Published private(set) var plan: Plan
    @Published var focus: Day
    @Published var tab: SectionTab = .planner
    @Published var singleDay = false
    @Published var modal: Sheet?
    @Published var message: String?
    @Published var now: Date
    @Published var showAll = false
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

    func add(on day: Day? = nil, at start: Int? = nil) {
        let minutes = min(60, 1440 - (start ?? 0))
        modal = .task(Entry("", category: plan.categories[0].id, day: day ?? focus,
                            start: start, minutes: minutes))
    }

    var days: [Day] { singleDay ? [focus] : focus.week }

    func move(_ item: Entry, to day: Day, at minute: Int?) {
        guard item.achievement == nil else { return }
        do {
            try update { try $0.save(item.placement(on: day, at: minute)) }
            focus = day
        } catch { message = error.localizedDescription }
    }

    var today: Day { Day(now) }

    var currentMinute: Int {
        let c = Day.calendar.dateComponents([.hour, .minute], from: now)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
