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
        let maximum = max(1, values.map(\.planned).max() ?? 1)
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
                if total.count == 0 {
                    Rule().padding(.top, 24)
                    VStack(spacing: 12) {
                        Text("No blocks scheduled this week").font(.heading(20))
                        Text("Drag a task onto the calendar to see time by category.")
                            .foregroundStyle(Color.muted)
                        Button("Go to planner") { store.tab = .planner }
                            .buttonStyle(ActionStyle()).padding(.top, 6)
                    }.frame(maxWidth: .infinity).padding(.top, 100)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(duration(total.calendarMinutes)).font(.heading(38)).tracking(-1)
                        Text("scheduled in \(total.count) \(total.count == 1 ? "block" : "blocks")")
                            .font(.system(size: 16)).foregroundStyle(Color.muted)
                    }.padding(.top, 30)
                    if total.calendarMinutes < total.planned {
                        Text("Shared time counts once in the weekly total. Each category includes the full duration of its tasks.")
                            .font(.system(size: 13)).foregroundStyle(Color.muted).padding(.top, 6)
                    }
                    HStack {
                        Text("Category")
                        Spacer()
                        Text("Scheduled").frame(width: 108, alignment: .trailing)
                        Text("Blocks").frame(width: 80, alignment: .trailing)
                    }.font(.system(size: 13, weight: .medium)).foregroundStyle(Color.muted).padding(.vertical, 12).padding(.top, 25)
                    Rule()
                    ForEach(Array(groups.enumerated()), id: \.element.id) { i, category in
                        let totals = values[i]
                        HStack {
                            Circle().fill(category.swatch.solid).frame(width: 11, height: 11)
                            Text(category.name).lineLimit(2).frame(width: 160, alignment: .leading)
                            GeometryReader { geo in
                                Rectangle().fill(category.swatch.solid.opacity(0.75))
                                    .frame(width: geo.size.width * CGFloat(totals.planned) / CGFloat(maximum))
                            }.frame(height: 12).padding(.horizontal, 12).accessibilityHidden(true)
                            Text(duration(totals.planned)).frame(width: 108, alignment: .trailing)
                            Text(String(totals.count)).frame(width: 80, alignment: .trailing)
                        }.font(.system(size: 15)).monospacedDigit().frame(minHeight: 62)
                        Rule()
                    }
                }
            }.frame(maxWidth: 970).padding(38).frame(maxWidth: .infinity)
        }
    }
}
