import SwiftUI
import DayfoldCore

struct PriorityEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @LocalState private var draft: DayPriority
    @LocalState private var confirmDelete = false
    @LocalState private var error = ""
    @FocusState private var writing: Bool

    init(priority: DayPriority) {
        _draft = LocalState(initialValue: priority)
    }

    private var existing: Bool { store.plan.priorities.contains { $0.id == draft.id } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(existing ? "Edit priority" : "New priority").font(.heading(23))
                Spacer()
                if existing {
                    Button { confirmDelete = true } label: { Image(systemName: "trash") }
                        .buttonStyle(ActionStyle(flat: true))
                        .accessibilityLabel("Delete priority").help("Delete priority")
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("What do you want to keep in mind?").fontWeight(.medium)
                TextEditor(text: $draft.text)
                    .font(.system(size: 15)).lineSpacing(3)
                    .scrollContentBackground(.hidden).padding(6)
                    .frame(height: 110)
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(writing ? Color.signal : Color.rule))
                    .focused($writing).accessibilityLabel("Reminder")
            }
            HStack(spacing: 20) {
                DatePicker("From", selection: Binding(
                    get: { draft.start.date },
                    set: { draft.moveStart(to: Day($0)) }
                ), displayedComponents: .date)
                DatePicker("Through", selection: Binding(
                    get: { draft.end.date },
                    set: { draft.end = Day($0) }
                ), in: draft.start.date..., displayedComponents: .date)
            }
            HStack(spacing: 8) {
                ForEach([1, 7, 14], id: \.self) { days in
                    let label = days == 1 ? "1 day" : days == 7 ? "1 week" : "2 weeks"
                    Button(label) { draft.end = draft.start.adding(days - 1) }
                        .buttonStyle(ActionStyle(primary: draft.dayCount == days))
                        .accessibilityAddTraits(draft.dayCount == days ? .isSelected : [])
                }
                Spacer()
                Text(draft.dayCount == 1 ? "One day only" : "\(draft.dayCount) days in total")
                    .font(.system(size: 12)).foregroundStyle(Color.muted)
            }
            if !error.isEmpty { Text(error).foregroundStyle(Color.signal).fixedSize(horizontal: false, vertical: true) }
            Rule()
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.buttonStyle(ActionStyle(flat: true)).keyboardShortcut(.cancelAction)
                Button(existing ? "Save" : "Add priority") {
                    apply { try $0.savePriority(draft) }
                }.buttonStyle(ActionStyle(primary: true))
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(draft.text.trimmed.isEmpty || draft.end < draft.start)
            }
        }
        .padding(26).frame(width: 480).background(Color.paper)
        .onAppear { writing = true }
        .alert("Delete this priority?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { apply { $0.deletePriority(draft.id) } }
        } message: { Text("This removes the reminder from every day in its date range.") }
    }

    private func apply(_ change: (inout Plan) throws -> Void) {
        do {
            try store.update(change)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
