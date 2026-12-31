import SwiftUI
import DayfoldCore

#if !PREVIEW
@main
struct DayfoldApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        Window("Dayfold", id: "planner") {
            Root().environmentObject(store)
                .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in store.tick() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    store.tick()
                }
        }
        .defaultSize(width: 1280, height: 840)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Task") { store.add() }.keyboardShortcut("n")
                    .disabled(store.modal != nil)
                Button("New Priority") { store.addPriority() }.keyboardShortcut("n", modifiers: [.command, .shift])
                    .disabled(store.modal != nil)
            }
            CommandGroup(after: .saveItem) {
                Button("Backups…") { store.modal = .backups }
                    .disabled(store.modal != nil)
            }
            CommandMenu("Planner") { Group {
                ForEach(Array(SectionTab.allCases.enumerated()), id: \.offset) { i, tab in
                    Button(tab.rawValue) { store.tab = tab }
                        .keyboardShortcut(KeyEquivalent(Character(String(i + 1))))
                }
                Divider()
                Button("Today") { store.focus = store.today; store.tab = .planner; store.scrollRequest += 1 }
                    .keyboardShortcut("t")
                Button("Categories…") { store.modal = .categories }
                    .keyboardShortcut(",")
            }.disabled(store.modal != nil) }
        }
    }
}
#endif

struct Root: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                HStack(spacing: 9) {
                    Sunrise().frame(width: 25, height: 25)
                    Text("Dayfold").font(.custom("HelveticaNeue-Medium", size: 20)).tracking(-0.45)
                }.padding(.leading, 84).frame(width: 268, alignment: .leading)
                HStack(spacing: 10) {
                    ForEach(SectionTab.allCases, id: \.self) { tab in
                        NavButton(tab: tab, active: store.tab == tab) { store.tab = tab }
                    }
                }.fixedSize()
                Spacer()
                if store.backupIssue != nil || store.loadFailed {
                    Button { store.modal = .backups } label: {
                        ViewThatFits(in: .horizontal) {
                            Label("Check backup", systemImage: "exclamationmark.triangle").fixedSize()
                            Image(systemName: "exclamationmark.triangle")
                        }
                    }.buttonStyle(ActionStyle(flat: true)).padding(.trailing, 6)
                        .help("Check backup").accessibilityLabel("Check backup")
                }
                Button { store.add() } label: {
                    Label("New task", systemImage: "plus")
                        .padding(.horizontal, 2).frame(height: 33)
                }.buttonStyle(ActionStyle(primary: true)).fixedSize().help("New task (⌘N)")
            }.padding(.trailing, 22).frame(height: 58)
            Rule()
            switch store.tab {
            case .planner: Planner()
            case .weekly: Weekly()
            case .priorities: Priorities()
            }
        }
        .background(Color.paper)
        .frame(minWidth: 1020, minHeight: 680)
        .ignoresSafeArea(.container, edges: .top)
        .sheet(item: $store.modal) { sheet in
            Group {
                switch sheet {
                case let .task(entry): TaskEditor(entry: entry)
                case let .priority(priority): PriorityEditor(priority: priority)
                case .categories: Categories()
                case .backups: BackupPanel()
                }
            }.foregroundStyle(Color.ink).tint(.signal).preferredColorScheme(.light)
        }
        .alert("Dayfold", isPresented: Binding(get: { store.message != nil },
                                              set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
        .foregroundStyle(Color.ink)
        .tint(.signal)
        .preferredColorScheme(.light)
    }
}

struct NavButton: View {
    let tab: SectionTab
    let active: Bool
    var action: () -> Void
    @LocalState private var hovered = false

    var body: some View {
        Button(action: action) {
            Label(tab.rawValue, systemImage: tab.symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(active || hovered ? Color.ink : .muted)
                .padding(.horizontal, 12).frame(height: 33)
                .background(active ? Color.wash : hovered ? .oat : .clear, in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
        .onHover { hovered = $0 }
    }
}
