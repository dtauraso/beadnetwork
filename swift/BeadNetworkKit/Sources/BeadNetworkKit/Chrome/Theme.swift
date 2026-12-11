import SwiftUI

public enum Theme {
    public static let surface = Color(rgb: 0x2f2f37)
    public static let chip = Color(rgb: 0x34343d)
    public static let border = Color(rgb: 0x3a3a44)
    public static let accent = Color(rgb: 0x4ea1ff)
    public static let accentInk = Color(rgb: 0x04101f)
    public static let text = Color(rgb: 0xe7e7ea)
    public static let disabledOpacity = 0.45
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
