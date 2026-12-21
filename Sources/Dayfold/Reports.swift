import SwiftUI
import DayfoldCore

struct Weekly: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let week = store.focus.week
        let entries = store.plan.week(containing: store.focus)
        let total = Totals(entries)
        let groups = store.plan.categories
        let values = groups.map { group in Totals(entries.filter { $0.categoryID == group.id }) }
        let maximum = max(1, values.map { max($0.planned, $0.completed) }.max() ?? 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Weekly review").font(.heading(30)).tracking(-0.7)
                    Spacer()
                    Text(week[0].label(week[0].year == week[6].year ? "d MMM" : "d MMM yyyy") + " – " + week[6].label("d MMM yyyy"))
                        .font(.system(size: 16, weight: .regular))
                    Arrows(unit: "week") { store.focus = store.focus.adding(7 * $0) }
                    Button("This week") { store.focus = store.today }.buttonStyle(ActionStyle())
                }
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(duration(total.completed)).font(.heading(38)).tracking(-1)
                    Text("spent across \(total.count) \(total.count == 1 ? "task" : "tasks")")
                    Text("·  \(duration(total.planned)) planned").foregroundStyle(Color.muted)
                }.font(.system(size: 16)).padding(.top, 30).padding(.bottom, 25)
                HStack {
                    Text("Category")
                    Spacer()
                    Text("Planned").frame(width: 108, alignment: .trailing)
                    Text("Completed").frame(width: 108, alignment: .trailing)
                    Text("Tasks done").frame(width: 100, alignment: .trailing)
                }.font(.system(size: 13, weight: .medium)).foregroundStyle(Color.muted).padding(.vertical, 12)
                Rule()
                ForEach(Array(groups.enumerated()), id: \.element.id) { i, category in
                    let totals = values[i]
                    HStack {
                        Circle().fill(category.swatch.solid).frame(width: 11, height: 11)
                        Text(category.name).fontWeight(.regular).lineLimit(2).frame(width: 160, alignment: .leading)
                        GeometryReader { geo in
                            VStack(alignment: .leading, spacing: 3) {
                                Rectangle().fill(category.swatch.fill)
                                    .frame(width: geo.size.width * CGFloat(totals.planned) / CGFloat(maximum))
                                Rectangle().fill(category.swatch.solid)
                                    .frame(width: geo.size.width * CGFloat(totals.completed) / CGFloat(maximum))
                            }
                        }.frame(height: 22).padding(.horizontal, 12)
                        Text(duration(totals.planned)).frame(width: 108, alignment: .trailing)
                        Text(duration(totals.completed)).fontWeight(.medium).frame(width: 108, alignment: .trailing)
                        Text(String(totals.count)).frame(width: 100, alignment: .trailing)
                    }.font(.system(size: 15)).monospacedDigit().frame(minHeight: 62)
                    Rule()
                }
                Text("Pale bars show scheduled time. Solid bars show the minutes you logged, including unscheduled tasks. Both use the task date.")
                    .foregroundStyle(Color.muted).padding(.top, 18)
                if total.count == 0 {
                    Text("Open a task and choose Finish task to record your first result for this week.").padding(.top, 12)
                }
            }.frame(maxWidth: 970).padding(38).frame(maxWidth: .infinity)
        }
    }
}

struct Logbook: View {
    @EnvironmentObject var store: Store
    @LocalState private var category: UUID?
    @LocalState private var search = ""

    var body: some View {
        let entries = store.plan.log.filter { entry in
            (category == nil || entry.categoryID == category) &&
            (search.trimmed.isEmpty || [entry.title, entry.goal, entry.achievement?.result ?? ""].contains {
                $0.localizedCaseInsensitiveContains(search.trimmed)
            })
        }
        let groups = Dictionary(grouping: entries, by: \.day)
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text("Achievements").font(.heading(30)).tracking(-0.7)
                Spacer()
                TextField("", text: $search).frame(width: 182).controlSize(.large)
                    .accessibilityLabel("Search log")
                    .overlay(alignment: .leading) {
                        if search.isEmpty {
                            Text("Search log").foregroundStyle(Color.muted).padding(.leading, 9)
                                .allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                Picker("Category", selection: $category) {
                    Text("All categories").tag(nil as UUID?)
                    ForEach(store.plan.categories) { group in Text(group.name).tag(Optional(group.id)) }
                }.frame(width: 155).labelsHidden()
            }.padding(.bottom, 28)
            if entries.isEmpty {
                VStack(spacing: 14) {
                    Sunrise().frame(width: 56, height: 56)
                    Text(store.plan.log.isEmpty ? "Your first achievement goes here" : "No results found").font(.heading(20))
                    Text(store.plan.log.isEmpty ? "Open a task, choose Finish task and write down what you achieved." : "Try another search or category.")
                        .foregroundStyle(Color.muted)
                    if store.plan.log.isEmpty {
                        Button("Go to planner") { store.tab = .planner }.buttonStyle(ActionStyle())
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(groups.keys.compactMap { $0 }.sorted(by: >), id: \.self) { date in
                            Text(date.label("EEEE, d MMMM yyyy")).font(.heading(17)).padding(.vertical, 12)
                            Rule()
                            ForEach(groups[date] ?? []) { entry in
                                LogRow(entry: entry)
                                Rule()
                            }
                            Spacer(minLength: 18)
                        }
                    }
                }
            }
        }.frame(maxWidth: 970).padding(38).frame(maxWidth: .infinity)
    }
}

struct LogRow: View {
    @EnvironmentObject var store: Store
    let entry: Entry
    @LocalState private var hover = false
    var body: some View {
        let group = store.plan.category(entry.categoryID)
        Button { store.modal = .task(entry) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(group.swatch.solid)
                VStack(alignment: .leading, spacing: 7) {
                    Text(entry.achievement?.result ?? "").font(.system(size: 16, weight: .regular))
                        .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading).textSelection(.enabled)
                    Text(entry.title).foregroundStyle(Color.muted)
                }
                Spacer()
                Text(group.name).foregroundStyle(group.swatch.text).lineLimit(2).frame(maxWidth: 150, alignment: .trailing)
                Text(duration(entry.achievement?.minutes ?? 0)).monospacedDigit().frame(width: 80, alignment: .trailing)
                Image(systemName: "chevron.right").foregroundStyle(Color.muted)
            }.padding(.vertical, 18).padding(.horizontal, 8)
            .background(hover ? Color.oat : .clear).contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hover = $0 }
    }
}
