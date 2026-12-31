import SwiftUI
import DayfoldCore

private extension DayPriority {
    var dateLabel: String {
        if start == end { return start.label("d MMM yyyy") }
        let format = start.year != end.year ? "d MMM yyyy" : start.month != end.month ? "d MMM" : "d"
        return start.label(format) + " – " + end.label("d MMM yyyy")
    }
}

private struct PriorityStar: View {
    var size: CGFloat = 15
    var body: some View {
        Image(systemName: "star.fill")
            .foregroundStyle(Color(hex: 0xF5CE5A))
            .overlay(Image(systemName: "star").foregroundStyle(Color(hex: 0xA97B16)))
            .font(.system(size: size, weight: .light))
            .accessibilityHidden(true)
    }
}

/// Keep the text out of the grid and hover help until the user opens a star.
struct PriorityMarker: View {
    @EnvironmentObject var store: Store
    let day: Day
    let items: [DayPriority]
    @LocalState private var showing = false
    @LocalState private var hovered = false

    var body: some View {
        if items.isEmpty {
            Color.clear.frame(height: 30)
        } else {
            let count = items.count == 1 ? "1 priority" : "\(items.count) priorities"
            Button { showing.toggle() } label: {
                HStack(spacing: 4) {
                    PriorityStar()
                    if items.count > 1 {
                        Text(String(items.count)).font(.system(size: 12)).foregroundStyle(Swatch.ochre.text)
                    }
                }
                .frame(minWidth: 48, minHeight: 25)
                .background(hovered || showing ? Swatch.ochre.fill : Color(hex: 0xFFF9E8), in: RoundedRectangle(cornerRadius: 6))
                .frame(height: 30).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovered = $0 }
            .help("Show \(count) for " + day.label("d MMMM"))
            .accessibilityLabel("Show \(count) for " + day.label("EEEE d MMMM yyyy"))
            .popover(isPresented: $showing, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        PriorityStar()
                        Text(day.label("EEEE, d MMMM")).font(.heading(17))
                    }
                    ViewThatFits(in: .vertical) {
                        notes.fixedSize(horizontal: false, vertical: true)
                        ScrollView { notes }
                    }.frame(maxHeight: 270)
                    Rule()
                    HStack {
                        Button("All priorities") {
                            showing = false
                            store.tab = .priorities
                        }.buttonStyle(ActionStyle(flat: true))
                        Spacer()
                        Button {
                            showing = false
                            store.addPriority(on: day)
                        } label: {
                            Label("Add priority", systemImage: "plus")
                        }.buttonStyle(ActionStyle())
                    }
                }
                .padding(18).frame(width: 336).background(Color.paper)
                .foregroundStyle(Color.ink).preferredColorScheme(.light)
            }
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(items) { item in
                if item.id != items.first?.id { Rule() }
                Text(item.text).font(.system(size: 15)).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                if item.start != item.end {
                    Text(item.dateLabel).font(.system(size: 12)).foregroundStyle(Color.muted)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Priorities: View {
    @EnvironmentObject var store: Store
    @LocalState private var showPast = false

    var body: some View {
        let items = store.plan.priorities
        let active = items.filter { $0.includes(store.today) }.sorted { $0.end < $1.end }
        let upcoming = items.filter { $0.start > store.today }.sorted { $0.start < $1.start }
        let past = items.filter { $0.end < store.today }.sorted { $0.end > $1.end }
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Priorities").font(.heading(30)).tracking(-0.7)
                Spacer()
                if !items.isEmpty { newPriority }
            }.padding(.bottom, 28)
            if items.isEmpty {
                VStack(spacing: 12) {
                    PriorityStar(size: 28)
                    Text("What do you want to keep in mind?").font(.heading(21))
                    Text("Write a reminder and choose its dates. Click the star above each day to read it.")
                        .foregroundStyle(Color.muted).multilineTextAlignment(.center)
                        .frame(maxWidth: 350).fixedSize(horizontal: false, vertical: true)
                    newPriority.padding(.top, 6)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if !active.isEmpty { section("Today", items: active) }
                        if !upcoming.isEmpty { section("Upcoming", items: upcoming) }
                        if !past.isEmpty {
                            DisclosureGroup(isExpanded: $showPast) {
                                rows(past)
                            } label: {
                                Text("Past (\(past.count))").font(.heading(17)).foregroundStyle(Color.muted)
                            }.padding(.vertical, 12)
                        }
                    }
                }
            }
        }.frame(maxWidth: 970).padding(38).frame(maxWidth: .infinity)
    }

    private var newPriority: some View {
        Button { store.addPriority() } label: {
            Label("New priority", systemImage: "plus")
        }.buttonStyle(ActionStyle(primary: true)).help("New priority (⇧⌘N)")
    }

    private func section(_ title: String, items: [DayPriority]) -> some View {
        Group {
            Text(title).font(.heading(17)).padding(.vertical, 12)
            rows(items)
            Spacer(minLength: 18)
        }
    }

    private func rows(_ items: [DayPriority]) -> some View {
        Group {
            Rule()
            ForEach(items) { item in
                PriorityRow(item: item)
                Rule()
            }
        }
    }
}

private struct PriorityRow: View {
    @EnvironmentObject var store: Store
    let item: DayPriority
    @LocalState private var hovered = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button { store.modal = .priority(item) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    PriorityStar()
                    Text(item.text).font(.system(size: 16)).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 18)
                    Text(item.dateLabel).foregroundStyle(Color.muted).fixedSize()
                    Image(systemName: "pencil").foregroundStyle(Color.muted)
                }
                .padding(.vertical, 18).contentShape(Rectangle())
            }.buttonStyle(.plain).help("Edit priority").accessibilityHint("Edit priority")
            Button {
                store.focus = item.includes(store.today) ? store.today : item.start
                store.tab = .planner
            } label: {
                Image(systemName: "calendar").frame(width: 18)
            }.buttonStyle(ActionStyle(flat: true)).help("Show in planner").accessibilityLabel("Show in planner")
        }
        .padding(.horizontal, 8)
        .background(hovered ? Color.oat : .clear)
        .onHover { hovered = $0 }
    }
}
