import SwiftUI

struct SheetCell: ButtonStyle {
    var on = false
    var dim = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Board.px, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, 6)
            .frame(minHeight: Board.rowH)
            .foregroundStyle(dim ? Board.mute : Board.ink)
            .background(on ? Board.on : Board.white, in: RoundedRectangle(cornerRadius: 3))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Board.edge))
            .contentShape(RoundedRectangle(cornerRadius: 3))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SheetGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: Board.smallPx))
                .foregroundStyle(Board.mute)
            content
        }
        .padding(12)
    }
}
