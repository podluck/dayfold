import SwiftUI
import DayfoldCore

struct StartTimePicker: View {
    @Binding var start: Int?
    let currentHour: Int
    @LocalState private var showing = false

    var body: some View {
        let label = start.map(clockTime) ?? "No time"
        Button { showing = true } label: {
            HStack(spacing: 8) {
                Text(label).monospacedDigit()
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.muted)
            }.frame(width: 76)
        }
        .buttonStyle(ActionStyle())
        .accessibilityLabel("Start time")
        .accessibilityValue(label)
        .popover(isPresented: $showing) {
            TimeChoices(start: start, currentHour: currentHour) { minute in
                start = minute
                showing = false
            }
        }
    }
}

private struct TimeChoices: View {
    let start: Int?
    let select: (Int?) -> Void
    @LocalState private var hour: Int

    init(start: Int?, currentHour: Int, select: @escaping (Int?) -> Void) {
        self.start = start
        self.select = select
        _hour = LocalState(initialValue: start.map { $0 / 60 } ?? currentHour)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Hour").font(.system(size: 13, weight: .medium))
                Spacer()
                if start != nil {
                    Button("Clear time") { select(nil) }
                        .buttonStyle(ActionStyle(flat: true))
                        .help("Keep the date and return this task to the list")
                }
            }.frame(height: 30)

            // Browsing hours leaves the draft unchanged until a time is chosen.
            Grid(horizontalSpacing: 4, verticalSpacing: 3) {
                ForEach(0..<4, id: \.self) { row in
                    GridRow {
                        ForEach(0..<6, id: \.self) { column in
                            let value = row * 6 + column
                            Button { hour = value } label: {
                                Text(String(format: "%02d", value)).frame(width: 28)
                            }
                            .buttonStyle(ActionStyle(primary: hour == value, flat: true))
                            .accessibilityLabel("Hour \(value)")
                            .accessibilityAddTraits(hour == value ? .isSelected : [])
                        }
                    }
                }
            }
            Rule().padding(.vertical, 4)
            Text("Start time").font(.system(size: 13, weight: .medium))
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { quarter in
                    let value = hour * 60 + quarter * 15
                    Button { select(value) } label: {
                        Text(clockTime(value)).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(ActionStyle(primary: start == value))
                    .accessibilityAddTraits(start == value ? .isSelected : [])
                }
            }
        }
        .monospacedDigit()
        .frame(width: 272).padding(16)
        .foregroundStyle(Color.ink).background(Color.paper)
    }
}
