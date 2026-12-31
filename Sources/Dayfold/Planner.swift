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
                        .contextMenu {
                            Button("New priority for " + day.label("d MMMM") + "…") {
                                store.addPriority(on: day)
                            }
                        }
                    }
                }.padding(.bottom, 6)
                let priorities = store.days.map { (day: $0, items: store.plan.priorities(on: $0)) }
                if priorities.contains(where: { !$0.items.isEmpty }) {
                    HStack(spacing: 0) {
                        Text("All day").font(.system(size: 11)).foregroundStyle(Color.muted)
                            .frame(width: gutter)
                        ForEach(priorities, id: \.day) { column in
                            PriorityMarker(day: column.day, items: column.items)
                                .frame(maxWidth: .infinity)
                        }
                    }.padding(.bottom, 5)
                }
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
                            DayColumn(day: day)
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

    var body: some View {
        ZStack(alignment: .topLeading) {
            (day == store.focus ? Color.signal.opacity(0.035) : .clear)
                .contentShape(Rectangle())
                .onTapGesture { location in
                    store.add(on: day, at: Entry.snapped(location.y * 60 / hour))
                }
            Rule(vertical: true)
            GeometryReader { geo in
                ForEach(store.plan.blocks(on: day, preview: store.landing)) { slot in
                    let gap = min(3, geo.size.width / CGFloat(slot.columnCount + 1) * 0.15)
                    let stride = (geo.size.width - gap) / CGFloat(slot.columnCount)
                    Block(entry: slot.entry, width: stride - gap,
                          height: CGFloat(slot.entry.minutes) * hour / 60 - 2,
                          isPreview: store.landing?.id == slot.id && store.landing?.scheduledDay == day)
                        .offset(x: gap + CGFloat(slot.column) * stride, y: CGFloat(slot.start) * hour / 60 + 1)
                }
            }
            if day == store.today {
                Rectangle().fill(Color.signal.opacity(0.70)).frame(height: 1)
                    .overlay(alignment: .leading) {
                        Circle().fill(Color.signal).frame(width: 7, height: 7).offset(x: -3)
                    }
                    .offset(y: CGFloat(store.currentMinute) * hour / 60)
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
    let width: CGFloat
    let height: CGFloat
    let isPreview: Bool
    @LocalState private var hovering = false

    var body: some View {
        let category = store.plan.category(entry.categoryID)
        let valid = !isPreview || (try? store.plan.validate(entry)) != nil
        let ink = valid ? category.swatch.text : Color.signal
        let narrow = width < 84
        let compact = height < 42 || narrow
        let titleSize: CGFloat = width < 52 ? 11 : (compact ? 12 : 13)
        let titleLines = narrow ? min(5, max(1, Int((height - 22) / 15))) : (height >= 68 ? 2 : 1)
        let shape = RoundedRectangle(cornerRadius: compact ? 4 : 7)
        let start = clockTime(entry.start ?? 0)
        return VStack(alignment: .leading, spacing: compact ? 1 : 4) {
            if isPreview {
                if valid {
                    Text(start).font(.system(size: 11, weight: .medium)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.8)
                } else if narrow {
                    Image(systemName: "nosign").font(.system(size: 11))
                } else {
                    Text("Unavailable").font(.system(size: 12)).lineLimit(1)
                }
            }
            if !isPreview || height >= 33 {
                Text(width < 32 ? String(entry.title.prefix(width < 24 ? 1 : 2)) : entry.title)
                    .font(.system(size: titleSize, weight: .medium))
                    .lineLimit(titleLines).allowsTightening(true).minimumScaleFactor(0.9)
            }
            if !isPreview && height >= 33 && width >= 38 {
                Text(narrow ? start : entry.timeRange)
                    .font(.system(size: 11)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.9)
            }
            if height >= 85 && !narrow && !isPreview {
                Spacer(minLength: 1)
                HStack(spacing: 5) {
                    Circle().fill(category.swatch.solid).frame(width: 7, height: 7)
                    Text(category.name).font(.system(size: 11, weight: .regular)).lineLimit(1)
                }
            }
        }
        .padding(.horizontal, narrow ? min(4, width * 0.06) : compact ? 5 : 7)
        .padding(.vertical, height < 42 ? 1 : narrow ? 4 : 6)
        .frame(width: width, height: height, alignment: .topLeading)
        .foregroundStyle(ink)
        .background(isPreview ? Color.paper.opacity(0.94) : category.swatch.fill, in: shape)
        .overlay {
            if isPreview {
                shape.strokeBorder(ink, style: StrokeStyle(lineWidth: 1.5, dash: [4, 2]))
            } else if hovering {
                shape.strokeBorder(category.swatch.solid)
            }
        }
        .contentShape(Rectangle()).clipped()
        .onHover { hovering = $0 }
        .onTapGesture { store.modal = .task(entry) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(entry.title), \(category.name), \(entry.timeRange)")
        .accessibilityAction { store.modal = .task(entry) }
        .help("\(entry.title) · \(category.name)\n\(entry.timeRange)" + (entry.notes.isEmpty ? "" : "\n" + entry.notes))
        .contextMenu { TaskMenu(entry: entry) }
        .gesture(store.drag(entry))
    }
}

struct TaskMenu: View {
    @EnvironmentObject var store: Store
    let entry: Entry
    var body: some View {
        Button("Edit task…") { store.modal = .task(entry) }
        if let day = entry.scheduledDay {
            Button("New task at same time…") { store.add(on: day, at: entry.start, minutes: entry.minutes) }
            Button("Return to task list") { store.move(entry, to: day, at: nil) }
        }
        Button("Duplicate…") {
            store.modal = .task(Entry(entry.title, notes: entry.notes, category: entry.categoryID,
                                      minutes: entry.minutes))
        }
    }
}
