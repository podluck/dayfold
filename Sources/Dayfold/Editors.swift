import SwiftUI
import DayfoldCore

struct TaskEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @LocalState private var draft: Entry
    @LocalState private var finishing: Bool
    @LocalState private var result: String
    @LocalState private var actual: String
    @LocalState private var error = ""
    @LocalState private var remove = false
    @LocalState private var reopen = false
    @FocusState private var focus: Field?
    private enum Field { case title, goal, result }
    private var existing: Bool { store.plan.entries.contains { $0.id == draft.id } }
    private var recorded: Bool { draft.achievement != nil }

    init(entry: Entry, finish: Bool) {
        _draft = LocalState(initialValue: entry)
        _finishing = LocalState(initialValue: finish || entry.achievement != nil)
        _result = LocalState(initialValue: entry.achievement?.result ?? "")
        _actual = LocalState(initialValue: String(entry.achievement?.minutes ?? entry.minutes))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(recorded ? "Achievement" : finishing ? "Finish task" : existing ? "Edit task" : "New task")
                    .font(.heading(23))
                Spacer()
                if existing {
                    Button { remove = true } label: { Image(systemName: "trash") }
                        .buttonStyle(ActionStyle(flat: true)).help("Delete task")
                }
            }
            Group {
                field("Task") {
                    TextField("What will you work on?", text: $draft.title).focused($focus, equals: .title)
                }
                field("Goal") {
                    TextField("What would you like to achieve?", text: $draft.goal, axis: .vertical)
                        .lineLimit(1...3).focused($focus, equals: .goal)
                }
            }.controlSize(.large)
            HStack(alignment: .top, spacing: 20) {
                field("Category") {
                    HStack(spacing: 5) {
                        Circle().fill(store.plan.category(draft.categoryID).swatch.solid).frame(width: 11, height: 11)
                        Picker("Category", selection: $draft.categoryID) {
                            ForEach(store.plan.categories) { group in Text(group.name).tag(group.id) }
                        }.labelsHidden().frame(width: 158)
                    }
                }
                field("Date") {
                    DatePicker("Date", selection: Binding(get: { draft.day.date },
                                                          set: { draft.day = Day($0) }),
                               displayedComponents: .date).labelsHidden()
                }
            }
            HStack(alignment: .top, spacing: 20) {
                field("Start") {
                    Picker("Start", selection: $draft.start) {
                        Text("Unscheduled").tag(nil as Int?)
                        ForEach(0..<96, id: \.self) { i in Text(clockTime(i * 15)).tag(Optional(i * 15)) }
                    }.frame(width: 174).labelsHidden()
                }
                field("Planned time") {
                    HStack {
                        Stepper(value: $draft.minutes, in: 15...1440, step: 15) {
                            Text(duration(draft.minutes)).monospacedDigit().frame(minWidth: 64, alignment: .leading)
                        }.fixedSize()
                        Menu("Set") {
                            ForEach([15, 30, 45, 60, 90, 120, 180, 240, 480], id: \.self) { i in
                                Button(duration(i)) { draft.minutes = i }
                            }
                        }.fixedSize()
                    }
                }
            }
            Rule()
            if finishing {
                field("What did you achieve or learn?") {
                    TextField("Write a result for your log", text: $result, axis: .vertical)
                        .lineLimit(2...4).controlSize(.large).focused($focus, equals: .result)
                }
                HStack {
                    Text("Time spent").fontWeight(.regular)
                    TextField("Minutes", text: $actual).frame(width: 65).accessibilityLabel("Actual minutes")
                    Text("minutes")
                }
            }
            if !error.isEmpty { Text(error).foregroundStyle(Color.signal).fixedSize(horizontal: false, vertical: true) }
            HStack {
                if existing && !finishing {
                    Button("Finish task…") {
                        actual = String(draft.minutes)
                        finishing = true
                        focus = .result
                    }.buttonStyle(ActionStyle())
                } else if recorded {
                    Button("Reopen task") { reopen = true }.buttonStyle(ActionStyle())
                } else if finishing {
                    Button("Back") { finishing = false; error = "" }.buttonStyle(ActionStyle())
                }
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(ActionStyle(flat: true)).keyboardShortcut(.cancelAction)
                Button(finishing ? "Save achievement" : existing ? "Save" : "Add task") {
                    save()
                }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut(.defaultAction)
            }
        }
        .padding(26).frame(width: 470).background(Color.paper)
        .onAppear { focus = finishing ? .result : .title }
        .alert("Delete this task?", isPresented: $remove) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                do { try store.update { $0.delete(draft.id) }; dismiss() }
                catch { self.error = error.localizedDescription }
            }
        } message: { Text("The task and any logged achievement will be removed.") }
        .alert("Reopen this task?", isPresented: $reopen) {
            Button("Cancel", role: .cancel) {}
            Button("Reopen", role: .destructive) { save(reopening: true) }
        } message: { Text("This removes its result and completed minutes from the log and weekly review.") }
    }

    private func field<Content: View>(_ name: String, @ViewBuilder control: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.system(size: 13, weight: .medium))
            control().accessibilityLabel(name)
        }
    }

    private func save(reopening: Bool = false) {
        var item = draft
        if reopening {
            item.achievement = nil
        } else if finishing {
            item.achievement = Achievement(result: result, minutes: Int(actual.trimmed) ?? 0,
                                           logged: item.achievement?.logged ?? Date())
        }
        do {
            try store.update { try $0.save(item) }
            store.focus = item.day
            if !existing || reopening { store.tab = .planner }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct Categories: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @LocalState private var draft: DayfoldCore.Category?
    @LocalState private var error = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Categories").font(.heading(23))
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(store.plan.categories) { category in
                        HStack(spacing: 10) {
                            Circle().fill(category.swatch.solid).frame(width: 13, height: 13)
                            Text(category.name).lineLimit(1)
                            Spacer()
                            Button("Edit") { draft = category; error = "" }.buttonStyle(ActionStyle(flat: true))
                            Button { delete(category) } label: { Image(systemName: "minus.circle") }
                                .buttonStyle(ActionStyle(flat: true)).help("Remove unused category")
                        }.padding(.vertical, 5)
                        Rule()
                    }
                }
            }.frame(height: 182)
            if let value = draft {
                TextField("Category name", text: Binding(get: { draft?.name ?? "" }, set: { draft?.name = $0 }))
                    .controlSize(.large)
                HStack(spacing: 13) {
                    ForEach(Swatch.allCases, id: \.self) { swatch in
                        Button { draft?.swatch = swatch } label: {
                            Circle().fill(swatch.solid).frame(width: 27, height: 27)
                                .overlay {
                                    if value.swatch == swatch { Image(systemName: "checkmark").foregroundStyle(.white).bold() }
                                }
                        }.buttonStyle(.plain).accessibilityLabel(swatch.rawValue)
                    }
                }
            }
            if !error.isEmpty { Text(error).foregroundStyle(Color.signal) }
            HStack {
                if let draft {
                    Button("Cancel") { self.draft = nil; error = "" }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button("Save category") { save(draft) }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut(.defaultAction)
                } else {
                    Button("Add category") { draft = DayfoldCore.Category("", .rose); error = "" }.buttonStyle(ActionStyle())
                    Spacer()
                    Button("Done") { dismiss() }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut(.defaultAction)
                }
            }
        }.padding(26).frame(width: 410).background(Color.paper)
    }

    private func save(_ category: DayfoldCore.Category) {
        do { try store.update { try $0.saveCategory(category) }; draft = nil; error = "" }
        catch { self.error = error.localizedDescription }
    }

    private func delete(_ category: DayfoldCore.Category) {
        do { try store.update { try $0.deleteCategory(category.id) }; draft = nil; error = "" }
        catch { self.error = error.localizedDescription }
    }
}
