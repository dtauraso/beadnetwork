import SwiftUI

public enum Board {
    public static let ink = Color(rgb: 0x222222)
    public static let mute = Color(rgb: 0x555555)
    public static let card = Color(rgb: 0xf4f5f7)
    public static let guide = Color(rgb: 0xdde1e6)
    public static let on = Color(rgb: 0xe3eefc)
    public static let edge = Color(rgb: 0xc8ccd2)
    public static let accent = Color(rgb: 0x1565c0)
    public static let white = Color.white
    public static let warn = Color(rgb: 0xb26a00)
    public static let warnFill = Color(rgb: 0xfff4e0)
    public static let hair = Color(rgb: 0xf0f1f3)
    public static let dimInk = Color(rgb: 0xc4c7cc)
    public static let px: CGFloat = 13
    public static let chipPx: CGFloat = 12
    public static let smallPx: CGFloat = 11
    public static let radius: CGFloat = 4
    public static let rowH: CGFloat = 28
}

public struct BoardChip: ButtonStyle {
    var pri = false
    var lit = false

    public func makeBody(configuration: Configuration) -> some View {
        let fill = pri ? Board.accent : lit ? Board.on : Board.white
        let edge = pri || lit ? Board.accent : Board.edge
        configuration.label
            .font(.system(size: Board.chipPx))
            .padding(.horizontal, 7)
            .frame(minHeight: Board.rowH)
            .foregroundStyle(pri ? Board.white : lit ? Board.accent : Board.ink)
            .background(fill, in: RoundedRectangle(cornerRadius: Board.radius))
            .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(edge))
            .contentShape(RoundedRectangle(cornerRadius: Board.radius))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct BoardTabs: View {
    let tabs: [(label: String, tag: String)]
    @Binding var selected: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.tag) { t in
                let on = t.tag == selected
                Button { selected = t.tag } label: {
                    Text(t.label)
                        .font(.system(size: Board.px, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? Board.accent : Board.mute)
                        .padding(.horizontal, 12)
                        .frame(minHeight: Board.rowH + 4)
                        .background(on ? Board.white : Color.clear, in: Rectangle())
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(on ? Board.accent : Color.clear).frame(height: 2)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

extension View {
    func boardBox(fill: Color = Board.white) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: Board.radius))
            .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(Board.edge))
    }

    func boardPanel() -> some View {
        font(.system(size: Board.px))
            .foregroundStyle(Board.ink)
            .tint(Board.accent)
            .environment(\.colorScheme, .light)
            .background(Board.card)
    }
}
