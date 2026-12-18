import SwiftUI
import DayfoldCore

extension Color {
    init(hex: Int) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255,
                  green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let sage = Color(hex: 0xDCE9DF)
    static let pine = Color(hex: 0x355846)
    static let ink = Color(hex: 0x454D49)
    static let muted = Color(hex: 0x666E67)
    static let signal = Color(hex: 0x526F61)
    static let paper = Color(hex: 0xFEFEFB)
    static let oat = Color(hex: 0xF7F8F3)
    static let rule = Color(hex: 0xE5E8E1)
    static let wash = Color(hex: 0xEFF1EB)
}

extension Swatch {
    private var colors: (Int, Int, Int) {
        switch self {
        case .blue:    (0x7490B1, 0xE9EFF6, 0x415B76)
        case .leaf:    (0x769671, 0xE8F0E3, 0x446143)
        case .lilac:   (0x9986B2, 0xF1ECF7, 0x65547A)
        case .apricot: (0xC98C68, 0xFAEDE3, 0x825437)
        case .rose:    (0xC65B78, 0xF9DFE7, 0x853851)
        case .teal:    (0x218581, 0xD6EFEB, 0x155955)
        case .ochre:   (0xB68C28, 0xFAEFC3, 0x6B4E0F)
        case .slate:   (0x687387, 0xE4E8F0, 0x3B495E)
        }
    }
    var solid: Color { Color(hex: colors.0) }
    var fill: Color { Color(hex: colors.1) }
    var text: Color { Color(hex: colors.2) }
}

extension Font {
    static func heading(_ size: CGFloat) -> Font { .custom("HelveticaNeue", size: size) }
}

struct Rule: View {
    var vertical = false
    var body: some View {
        Color.rule.frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }
}

struct ActionStyle: ButtonStyle {
    var primary = false
    var flat = false
    func makeBody(configuration: Configuration) -> some View {
        StyledButton(configuration: configuration, primary: primary, flat: flat)
    }

    struct StyledButton: View {
        let configuration: Configuration
        let primary: Bool
        let flat: Bool
        @LocalState var hover = false
        @Environment(\.isEnabled) var enabled
        var body: some View {
            configuration.label
                .font(.system(size: 13, weight: .regular))
                .padding(.horizontal, flat ? 7 : 12)
                .frame(minHeight: 30)
                .foregroundStyle(primary ? Color.pine : .ink)
                .background(primary ? Color.sage : hover ? .wash : flat ? .clear : .paper)
                .overlay {
                    if !primary && !flat { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.rule) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
                .brightness(configuration.isPressed ? -0.10 : primary && hover ? -0.045 : 0)
                .opacity(enabled ? 1 : 0.45)
                .onHover { hover = $0 }
        }
    }
}

struct Sunrise: View {
    var body: some View {
        Circle().fill(LinearGradient(stops: [
            .init(color: Color(hex: 0xFFF0C3), location: 0),
            .init(color: Color(hex: 0xFFDEB5), location: 0.39),
            .init(color: Color(hex: 0xFFBE96), location: 0.72),
            .init(color: Color(hex: 0xF57D40), location: 1)
        ], startPoint: UnitPoint(x: 0.64, y: 0.02), endPoint: UnitPoint(x: 0.36, y: 0.98)))
        .accessibilityHidden(true)
    }
}

// Use the property wrapper also on Command Line Tools without SwiftUIMacros.
typealias LocalState<Value> = SwiftUI.State<Value>

struct Arrows: View {
    var unit: String
    var change: (Int) -> Void
    var body: some View {
        HStack(spacing: 0) {
            ForEach([-1, 1], id: \.self) { sign in
                let label = (sign < 0 ? "Previous " : "Next ") + unit
                Button { change(sign) } label: {
                    Image(systemName: sign < 0 ? "chevron.left" : "chevron.right").frame(width: 13)
                }.buttonStyle(ActionStyle(flat: true)).help(label).accessibilityLabel(label)
            }
        }
    }
}
