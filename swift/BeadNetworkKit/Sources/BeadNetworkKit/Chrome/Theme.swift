import SwiftUI

public enum Theme {
    public static let surface = Color(rgb: 0x2f2f37)
    public static let chip = Color(rgb: 0x34343d)
    public static let border = Color(rgb: 0x3a3a44)
    public static let accent = Color(rgb: 0x4ea1ff)
    public static let accentInk = Color(rgb: 0x04101f)
    public static let text = Color(rgb: 0xe7e7ea)
    public static let disabledOpacity = 0.45
    public static let radiusPanel: CGFloat = 8
    public static let radiusChip: CGFloat = 6
    public static let fontSize: CGFloat = 11
    public static let fontHeading: CGFloat = 9.5
    public static let booting = "starting the network…"
}

extension Color {
    init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xff) / 255,
            green: Double((rgb >> 8) & 0xff) / 255,
            blue: Double(rgb & 0xff) / 255
        )
    }
}

public struct Boot: View {
    public init() {}

    public var body: some View {
        Text(Theme.booting)
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension View {
    public func beadTheme() -> some View {
        tint(Theme.accent)
            .foregroundStyle(Theme.text)
            .preferredColorScheme(.dark)
    }
}

public struct ChipBox: ViewModifier {
    var active = false

    public func body(content: Content) -> some View {
        content
            .font(.system(size: Theme.fontSize, weight: .semibold))
            .padding(.horizontal, 9)
            .frame(minHeight: 30)
            .foregroundStyle(active ? Theme.accentInk : Theme.text)
            .background(active ? Theme.accent : Theme.chip, in: RoundedRectangle(cornerRadius: Theme.radiusChip))
            .overlay(RoundedRectangle(cornerRadius: Theme.radiusChip).strokeBorder(active ? Theme.accent : Theme.border))
            .contentShape(RoundedRectangle(cornerRadius: Theme.radiusChip))
    }
}

public struct ChipStyle: ButtonStyle {
    var active = false

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(ChipBox(active: active))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension View {
    public func chip(active: Bool = false) -> some View {
        modifier(ChipBox(active: active))
    }

    public func popoverBox() -> some View {
        font(.system(size: Theme.fontSize))
            .foregroundStyle(Theme.text)
            .padding(6)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.radiusPanel))
            .overlay(RoundedRectangle(cornerRadius: Theme.radiusPanel).strokeBorder(Theme.border))
            .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
    }
}
