import SwiftUI
import DayfoldCore

private let hour: CGFloat = 72
private let gutter: CGFloat = 66

extension Store {
    private func dropTarget(_ entry: Entry, point: CGPoint) -> Entry? {
        if taskBounds.contains(point) {
            guard entry.start != nil, let day = entry.day else { return nil }
            return entry.placement(on: day, at: nil)
        }
        guard viewport.contains(point), gridBounds.contains(point) else { return nil }
        let fraction = (point.x - gridBounds.minX) / gridBounds.width
        let date = days[min(days.count - 1, Int(fraction * CGFloat(days.count)))]
        let start = Entry.snapped((point.y - gridBounds.minY) * 60 / hour)
        return entry.placement(on: date, at: start)
    }

    // One window coordinate system covers both independently scrolling panes.
    func drag(_ item: Entry) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { value in
                let next = self.dropTarget(item, point: value.location)
                if self.landing != next { self.landing = next }
            }
            .onEnded { value in
                self.landing = nil
                if let target = self.dropTarget(item, point: value.location), let day = target.day {
                    self.move(item, to: day, at: target.start)
                }
            }
    }
}

struct Planner: View {
    @EnvironmentObject var store: Store
    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) { Sidebar() }
                .frame(width: 268).background(Color.oat)
            Rule(vertical: true)
            VStack(spacing: 0) {
                ScheduleBar()
                HStack(spacing: 0) {
                    Color.clear.frame(width: gutter, height: 44)
                    ForEach(store.days) { day in
                        Button {
                            store.focus = day
                        } label: {
                            HStack(spacing: 6) {
                                Text(day.label(store.singleDay ? "EEEE" : "EEE"))
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundStyle(day == store.focus ? Color.ink : .muted)
                                Text(String(day.day)).font(.heading(16))
                                    .foregroundStyle(day == store.focus ? Color.pine : day == store.today ? .signal : .ink)
                                    .frame(width: 30, height: 30)
                                    .background(day == store.focus ? Color.sage : .clear, in: Circle())
                            }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        .accessibilityLabel(day.label("EEEE d MMMM"))
                        .accessibilityAddTraits(day == store.focus ? .isSelected : [])
                    }
                }.padding(.bottom, 6)
                Rule()
                Timeline()
            }
        }
    }
}

struct ScheduleBar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let start = store.days[0]
        let end = store.days.last!
        let span = start.month == end.month ? start.label("MMMM") : start.label("MMM") + " – " + end.label("MMM")
        HStack(spacing: 14) {
            HStack(spacing: 7) {
                Text(span).font(.heading(26)).tracking(-0.75)
                Text(end.label("yyyy")).font(.system(size: 25, weight: .light)).foregroundStyle(Color.muted)
            }
            Arrows(unit: store.singleDay ? "day" : "week") { store.focus = store.focus.adding($0 * store.days.count) }
            Spacer()
            Button("Today") { store.focus = store.today; store.scrollRequest += 1 }
                .buttonStyle(ActionStyle())
            Picker("Period", selection: $store.singleDay) {
                Text("Day").tag(true)
                Text("Week").tag(false)
            }.pickerStyle(.segmented).labelsHidden().frame(width: 128)
        }.padding(.horizontal, 24).frame(height: 68)
    }
}

struct Timeline: View {
    @EnvironmentObject var store: Store

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                ZStack(alignment: .topLeading) {
                    VStack(spacing: 0) {
                        ForEach(0..<24, id: \.self) { i in
                            HStack(alignment: .top, spacing: 0) {
                                Text(clockTime(i * 60)).font(.system(size: 11)).monospacedDigit()
                                    .foregroundStyle(Color.muted).frame(width: gutter)
                                    .offset(y: 3)
                                VStack(spacing: 0) {
                                    Rule()
                                    Spacer()
                                    Color.wash.frame(height: 1)
                                    Spacer()
                                }
                            }.frame(height: hour).id(i)
                        }
                    }
                    HStack(spacing: 0) {
                        ForEach(store.days) { day in
                            DayColumn(day: day, entries: store.plan.entries.filter { $0.day == day && $0.start != nil })
                        }
                    }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { store.gridBounds = $0 }
                    .padding(.leading, gutter)
                }.frame(height: 24 * hour).padding(.vertical, 11)
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { store.viewport = $0 }
            .onAppear { proxy.scrollTo(7, anchor: .top) }
            .onChange(of: store.scrollRequest) {
                proxy.scrollTo(max(0, store.currentMinute / 60 - 2), anchor: .top)
            }
        }
    }
}

struct DayColumn: View {
    @EnvironmentObject var store: Store
    let day: Day
    let entries: [Entry]

    var body: some View {
        ZStack(alignment: .topLeading) {
            (day == store.focus ? Color.signal.opacity(0.035) : .clear)
                .contentShape(Rectangle())
                .onTapGesture { location in
                    store.add(on: day, at: Entry.snapped(location.y * 60 / hour))
                }
            Rule(vertical: true)
            ForEach(entries) { item in
                let h = CGFloat(item.minutes) * hour / 60
                Block(entry: item, height: h - 2)
                    .padding(.horizontal, 3)
                    .offset(y: CGFloat(item.start ?? 0) * hour / 60 + 1)
            }
            if day == store.today {
                Rectangle().fill(Color.signal.opacity(0.70)).frame(height: 1)
                    .overlay(alignment: .leading) {
                        Circle().fill(Color.signal).frame(width: 7, height: 7).offset(x: -3)
                    }
                    .offset(y: CGFloat(store.currentMinute) * hour / 60)
                    .allowsHitTesting(false)
            }
            if let item = store.landing, item.day == day, let preview = item.start {
                let valid = (try? store.plan.validate(item)) != nil
                let tint = valid ? store.plan.category(item.categoryID).swatch.text : .signal
                Text(valid ? clockTime(preview) + (item.minutes >= 30 ? "  " + item.title : "") : "Unavailable")
                    .lineLimit(item.minutes >= 30 ? 2 : 1)
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(tint)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 5)
                    .frame(height: max(18, CGFloat(item.minutes) * hour / 60 - 2), alignment: .top)
                    .background(Color.paper.opacity(0.94))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(tint, style: StrokeStyle(lineWidth: 1.5, dash: [4, 2])))
                    .padding(.horizontal, 3).offset(y: CGFloat(preview) * hour / 60)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity).frame(height: hour * 24)
        .clipped()

    }
}

struct Block: View {
    @EnvironmentObject var store: Store
    let entry: Entry
    let height: CGFloat
    @LocalState private var hovering = false

    @ViewBuilder var body: some View {
        if entry.achievement == nil {
            face.gesture(store.drag(entry))
        } else {
            face
        }
    }

    var face: some View {
        let category = store.plan.category(entry.categoryID)
        let ink = category.swatch.text
        let done = entry.achievement != nil
        let compact = height < 42
        return VStack(alignment: .leading, spacing: compact ? 1 : 4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(entry.title).font(.system(size: compact ? 12 : 13, weight: .medium))
                    .lineLimit(height >= 68 ? 2 : 1).minimumScaleFactor(0.90)
                Spacer(minLength: 0)
                if done || hovering {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 13))
                        .onTapGesture { store.modal = .task(entry, finish: true) }
                        .help(done ? "View result" : "Finish task")
                }
            }
            if height >= 33 {
                Text(entry.timeRange).font(.system(size: 11)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.9)
            }
            if height >= 85 {
                Spacer(minLength: 1)
                HStack(spacing: 5) {
                    Circle().fill(category.swatch.solid).frame(width: 7, height: 7)
                    Text(category.name).font(.system(size: 11, weight: .regular)).lineLimit(1)
                }
            }
        }
        .padding(.horizontal, compact ? 5 : 7).padding(.vertical, compact ? 1 : 6)
        .frame(maxWidth: .infinity, alignment: .leading).frame(height: height, alignment: .topLeading)
        .foregroundStyle(ink)
        .background(category.swatch.fill, in: RoundedRectangle(cornerRadius: compact ? 4 : 7))
        .overlay {
            if hovering { RoundedRectangle(cornerRadius: compact ? 4 : 7).strokeBorder(category.swatch.solid) }
        }
        .contentShape(Rectangle()).clipped()
        .onHover { hovering = $0 }
        .onTapGesture { store.modal = .task(entry) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(entry.title), \(category.name), \(entry.timeRange)" + (done ? ", completed" : ""))
        .accessibilityAction { store.modal = .task(entry) }
        .help("\(entry.title) · \(category.name)\n\(entry.timeRange)\n\(entry.achievement?.result ?? entry.goal)")
        .contextMenu { TaskMenu(entry: entry) }
    }
}

struct TaskMenu: View {
    @EnvironmentObject var store: Store
    let entry: Entry
    var body: some View {
        Button("Edit task…") { store.modal = .task(entry) }
        if entry.achievement == nil {
            Button("Finish task…") { store.modal = .task(entry, finish: true) }
            if let day = entry.scheduledDay {
                Button("Return to task list") { store.move(entry, to: day, at: nil) }
            }
        }
        Button("Duplicate…") {
            store.modal = .task(Entry(entry.title, goal: entry.goal, category: entry.categoryID,
                                      minutes: entry.minutes))
        }
    }
}
