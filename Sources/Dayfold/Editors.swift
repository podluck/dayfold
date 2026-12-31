import SwiftUI
import DayfoldCore

struct TaskEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @LocalState private var draft: Entry
    @LocalState private var choosingDate = false
    @LocalState private var error = ""
    @LocalState private var remove = false
    @FocusState private var focus: Field?
    private enum Field { case title, notes }
    private var existing: Bool { store.plan.entries.contains { $0.id == draft.id } }

    init(entry: Entry) {
        _draft = LocalState(initialValue: entry)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(existing ? "Edit task" : "New task")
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
                field("Notes") {
                    TextField("Optional", text: $draft.notes, axis: .vertical)
                        .lineLimit(1...3).focused($focus, equals: .notes)
                }
            }.controlSize(.large)
            HStack(alignment: .top, spacing: 20) {
                field("Category") {
                    HStack(spacing: 5) {
                        let groups = store.taskCategories
                        let group = groups.first { $0.id == draft.categoryID }
                        Circle().fill(group?.swatch.solid ?? Color.muted).frame(width: 11, height: 11)
                        Picker("Category", selection: $draft.categoryID) {
                            ForEach(groups) { group in Text(group.name).tag(group.id) }
                        }.labelsHidden().frame(width: 158)
                    }
                }
                field("Duration") {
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
            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Date").font(.system(size: 13, weight: .medium))
                    HStack(spacing: 4) {
                        if let day = draft.day {
                            datePicker("Date", day: $draft.day, fallback: day)
                            Button { draft.clearDate() } label: {
                                Image(systemName: "xmark.circle").frame(width: 16)
                            }
                            .buttonStyle(ActionStyle(flat: true))
                            .help("Clear date and time").accessibilityLabel("Clear date and time")
                        } else {
                            Button { choosingDate = true } label: {
                                Label("Add date", systemImage: "calendar")
                            }
                            .buttonStyle(ActionStyle())
                            .popover(isPresented: $choosingDate) { dateChoices }
                            startNow
                        }
                    }.frame(width: draft.day == nil ? nil : 174, height: 30, alignment: .leading)
                }
                if let day = draft.day {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Start").font(.system(size: 13, weight: .medium))
                        HStack(spacing: 4) {
                            StartTimePicker(start: $draft.start, currentHour: store.currentMinute / 60)
                            if day == store.today { startNow }
                        }
                    }
                }
            }
            Rule()
            if !error.isEmpty { Text(error).foregroundStyle(Color.signal).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(ActionStyle(flat: true)).keyboardShortcut(.cancelAction)
                Button(existing ? "Save" : "Add task") {
                    save()
                }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut(.defaultAction)
            }
        }
        .padding(26).frame(width: 470).background(Color.paper)
        .onAppear { focus = .title }
        .onChange(of: draft) { error = "" }
        .alert("Delete this task?", isPresented: $remove) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                do { try store.update { $0.delete(draft.id) }; dismiss() }
                catch { self.error = error.localizedDescription }
            }
        }
    }

    private func field<Content: View>(_ name: String, @ViewBuilder control: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.system(size: 13, weight: .medium))
            control().accessibilityLabel(name)
        }
    }

    private var startNow: some View {
        Button {
            draft.startNow()
        } label: {
            Label(draft.day == nil ? "Start now" : "Now", systemImage: "clock")
                .foregroundStyle(Color.pine)
        }
        .buttonStyle(ActionStyle(flat: true))
        .help("Use the start of the current 15-minute block today")
    }

    private var dateChoices: some View {
        VStack(spacing: 10) {
            MonthGrid(anchor: store.focus, selected: nil, today: store.today, select: chooseDay)
            Rule()
            HStack {
                Button("Today") { chooseDay(store.today) }
                Button("Tomorrow") { chooseDay(store.today.adding(1)) }
            }.buttonStyle(ActionStyle())
            if let previous = draft.previousListDay {
                Button("Use previous date · " + previous.label("d MMM yyyy")) { chooseDay(previous) }
                    .buttonStyle(ActionStyle(flat: true))
            }
        }.frame(width: 238).padding(16).background(Color.paper)
    }

    private func chooseDay(_ day: Day) {
        choosingDate = false
        draft.day = day
    }

    private func datePicker(_ label: String, day: Binding<Day?>, fallback: Day) -> some View {
        DatePicker(label, selection: Binding(get: { (day.wrappedValue ?? fallback).date },
                                            set: { day.wrappedValue = Day($0) }),
                   displayedComponents: .date).labelsHidden()
    }

    private func save() {
        do {
            try store.saveTask(draft)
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
