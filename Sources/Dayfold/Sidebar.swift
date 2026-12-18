import SwiftUI
import DayfoldCore

struct Sidebar: View {
    @EnvironmentObject var store: Store
    var target: Bool { store.landing != nil && store.landing?.start == nil }
    @LocalState private var month: Day?
    var pending: [Entry] {
        store.plan.entries.filter {
            $0.achievement == nil && $0.start == nil && (store.showAll || $0.day == store.focus)
        }.sorted { $0.day < $1.day }
    }

    var body: some View {
        VStack(spacing: 0) {
            let shown = month ?? store.focus
            HStack {
                Text(shown.label("MMMM yyyy")).font(.heading(16))
                Spacer()
                Arrows(unit: "month") { month = shown.addingMonths($0) }
            }.padding(.bottom, 8)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2) {
                ForEach(0..<7, id: \.self) { i in
                    Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Color.muted).frame(height: 21)
                }
                ForEach(shown.monthGrid) { day in
                    MonthDay(day: day, selected: day == store.focus, today: day == store.today,
                             outside: day.month != shown.month,
                             pending: store.plan.entries.contains { $0.day == day && $0.start == nil && $0.achievement == nil }) {
                        store.focus = day
                        month = nil
                    }
                }
            }
        }.padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 16)
        .onChange(of: store.focus) { month = nil }
        .onChange(of: store.scrollRequest) { month = nil }
        Rule()
        VStack(spacing: 0) {
            HStack {
                Text("Task list").font(.heading(18))
                Spacer()
                Picker("Show tasks", selection: $store.showAll) {
                    Text(store.focus == store.today ? "Today" : store.focus.label("d MMM")).tag(false)
                    Text("All dates").tag(true)
                }.labelsHidden().frame(width: 100).controlSize(.small)
            }.padding(.horizontal, 20).padding(.top, 20)
            HStack {
                Text("Drag a task onto the calendar.").font(.system(size: 12)).foregroundStyle(Color.muted)
                Spacer()
            }.padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 13)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(pending) { entry in
                        PendingRow(entry: entry)
                        Rule()
                    }
                    if pending.isEmpty {
                        Button { store.add() } label: {
                            Label("Add a task", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 34)
                        }.buttonStyle(ActionStyle())
                    }
                }.padding(.horizontal, 17)
            }
        }
        .background(target ? Color.wash : .clear)
        .contentShape(Rectangle())
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { store.taskBounds = $0 }
        Rule()
        Button { store.modal = .categories } label: {
            HStack(spacing: 9) {
                HStack(spacing: 3) {
                    ForEach(store.plan.categories.prefix(5)) { category in
                        Circle().fill(category.swatch.solid).frame(width: 9, height: 9)
                    }
                }
                Text("Categories")
                Spacer()
                Image(systemName: "slider.horizontal.3")
            }
        }.buttonStyle(ActionStyle(flat: true)).padding(12)
    }
}

struct MonthDay: View {
    let day: Day
    let selected, today, outside, pending: Bool
    var select: () -> Void
    @LocalState var hovered = false
    var body: some View {
        Button(action: select) {
            Text(String(day.day)).font(.system(size: 12, weight: today || selected ? .medium : .regular))
                .foregroundStyle(selected ? .pine : today ? Color.signal : outside ? .muted : .ink)
                .frame(width: 26, height: 26)
                .background(selected ? Color.sage : hovered ? Color.rule : .clear, in: Circle())
                .overlay(alignment: .bottom) {
                    if pending { Circle().fill(selected ? .pine : Color.signal).frame(width: 3, height: 3).padding(.bottom, 2) }
                }
                .contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hovered = $0 }
        .accessibilityLabel(day.label("EEEE d MMMM yyyy") + (pending ? ", unscheduled tasks" : ""))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PendingRow: View {
    @EnvironmentObject var store: Store
    let entry: Entry
    @LocalState var hover = false

    var body: some View {
        let category = store.plan.category(entry.categoryID)
        HStack(spacing: 9) {
            VStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { _ in
                    HStack(spacing: 2) {
                        Circle().frame(width: 2.5, height: 2.5)
                        Circle().frame(width: 2.5, height: 2.5)
                    }
                }
            }.foregroundStyle(Color.muted).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(entry.title).font(.system(size: 14, weight: .regular)).lineLimit(2)
                HStack(spacing: 5) {
                    Circle().fill(category.swatch.solid).frame(width: 8, height: 8)
                    Text(category.name).lineLimit(1)
                    if store.showAll { Text(entry.day.label("d MMM")).fixedSize() }
                    Spacer(minLength: 0)
                    Text(duration(entry.minutes)).fixedSize()
                }.font(.system(size: 12)).foregroundStyle(Color.muted)
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 4)
        .background(hover ? Color.wash : .clear)
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .help(entry.goal)
        .onTapGesture { store.modal = .task(entry) }
        .accessibilityElement(children: .combine)
        .accessibilityAction { store.modal = .task(entry) }
        .gesture(store.drag(entry))
        .contextMenu { TaskMenu(entry: entry) }
    }
}
