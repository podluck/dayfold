import SwiftUI
import DayfoldCore

struct BackupPanel: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @LocalState private var problem: String?
    @LocalState private var candidate: Plan?
    @LocalState private var summary = ""
    @LocalState private var status = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Backups").font(.heading(24))
                Spacer()
                Button("Show in Finder") {
                    if let folder = store.backups?.folder { NSWorkspace.shared.open(folder) }
                }.buttonStyle(ActionStyle())
            }
            Text("Calendar").font(.heading(17))
            Text("Today, 14 days either side and all unscheduled tasks. The previous snapshot is kept for recovery. Your working calendar stays intact.")
            Text("Achievements").font(.heading(17))
            Text("A separate history keeps every result, including earlier versions of edited or removed entries.")
            if let date = store.lastBackup {
                Text("Local snapshot saved \(date.formatted(date: .abbreviated, time: .shortened))")
                    .foregroundStyle(Color.muted)
            }
            Rule()
            Text("Second copy").font(.heading(17))
            if let folder = store.secondFolder {
                Text(folder.path(percentEncoded: false)).lineLimit(2).truncationMode(.middle)
                Button("Stop copying") { store.selectSecond(nil); status = "Existing files remain in that folder." }
                    .buttonStyle(ActionStyle())
            } else {
                Text("Choose a private folder on another drive or in cloud storage. Anyone with access can read these files.")
                Button("Choose folder…") { chooseDestination() }.buttonStyle(ActionStyle())
                    .disabled(store.loadFailed)
            }
            Rule()
            if let issue = problem ?? store.backupIssue {
                Text(issue).foregroundStyle(Color.signal).lineLimit(4)
            } else if !status.isEmpty {
                Text(status).foregroundStyle(Color.signal)
            }
            HStack {
                Button("Restore…") { chooseSource() }.buttonStyle(ActionStyle())
                Button("Back up now") {
                    problem = nil
                    store.backUp()
                    status = "Backup checked. All changes are saved."
                }.buttonStyle(ActionStyle()).disabled(store.loadFailed)
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut(.defaultAction)
            }
        }
        .fixedSize(horizontal: false, vertical: true).padding(25).frame(width: 500)
        .background(Color.paper)
        .alert("Restore missing items?", isPresented: Binding(get: { candidate != nil },
                                                              set: { if !$0 { candidate = nil } })) {
            Button("Cancel", role: .cancel) {}
            Button("Restore") {
                guard let candidate else { return }
                do {
                    try store.restore(candidate)
                    status = "Restored missing items."
                    problem = nil
                } catch { problem = error.localizedDescription }
            }
        } message: { Text(summary) }
    }

    private func chooseDestination() {
        let picker = NSOpenPanel()
        picker.canChooseFiles = false
        picker.canChooseDirectories = true
        picker.canCreateDirectories = true
        picker.prompt = "Choose"
        picker.message = "Dayfold will create a private-use folder named Dayfold Backups here. Choose a location you trust."
        guard picker.runModal() == .OK, let url = picker.url else { return }
        let folder = url.appending(path: "Dayfold Backups")
        guard !FileManager.default.fileExists(atPath: folder.path) else {
            problem = "This location already contains Dayfold Backups. Choose a new folder to keep that copy intact."
            return
        }
        problem = nil
        status = ""
        store.selectSecond(folder)
    }

    private func chooseSource() {
        let picker = NSOpenPanel()
        picker.directoryURL = store.backups?.folder
        picker.message = "Choose Calendar.json or Previous.json with Achievements.jsonl beside it. Choose Achievements.jsonl alone to recover results only."
        picker.prompt = "Preview"
        guard picker.runModal() == .OK, let file = picker.url else { return }
        do {
            let backup = try Backups.recover(file)
            let current = Set(store.plan.entries.map(\.id))
            let missing = backup.entries.filter { !current.contains($0.id) }
            let count = missing.filter { $0.achievement != nil }.count
            guard !missing.isEmpty || store.loadFailed else {
                problem = "No missing tasks or results in this backup."
                return
            }
            summary = "\(missing.count) tasks, including \(count) achievements, will be restored. Existing tasks keep their edits. Conflicting blocks return to the task list."
            problem = nil
            candidate = backup
        } catch { problem = error.localizedDescription }
    }
}
