import SwiftUI

enum Card {
    static let blue = Color(rgb: 0x007aff)
    static let label2 = Color(rgb: 0x6e6e73)
    static let faint = Color(rgb: 0xc4c4c7)
    static let sep = Color(rgb: 0x3c3c43).opacity(0.18)
    static let fill = Color(rgb: 0x767680).opacity(0.12)
    static let lit = Color(rgb: 0x007aff).opacity(0.10)
    static let back = Color(rgb: 0xf2f2f7).opacity(0.96)
    static let touch: CGFloat = 44
    static let title: CGFloat = 20
}

struct CardPill: ButtonStyle {
    var lit = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 34)
            .foregroundStyle(lit ? Color.white : Card.blue)
            .background(lit ? Card.blue : Card.fill, in: Capsule())
            .contentShape(Capsule())
            .frame(minHeight: Card.touch)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct CardStepper: View {
    let value: String
    var lit = false
    var tap: (() -> Void)?
    let go: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            key("minus") { go(-1) }
            Rectangle().fill(Card.sep).frame(width: 1, height: 22)
            if let tap {
                Button(action: tap) { middle }
            } else {
                middle
            }
            Rectangle().fill(Card.sep).frame(width: 1, height: 22)
            key("plus") { go(1) }
        }
        .buttonStyle(.plain)
        .background(Card.fill, in: RoundedRectangle(cornerRadius: 9))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    var middle: some View {
        Text(value)
            .font(.system(size: 16, weight: .semibold).monospacedDigit())
            .foregroundStyle(lit ? Card.blue : Color.primary)
            .frame(minWidth: Card.touch, minHeight: Card.touch)
            .background(lit ? Card.lit : Color.clear)
            .contentShape(Rectangle())
    }

    func key(_ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Card.blue)
                .frame(width: Card.touch, height: Card.touch)
                .contentShape(Rectangle())
        }
    }
}

struct CardGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    if i > 0 {
                        Rectangle().fill(Card.sep).frame(height: 1).padding(.leading, 14)
                    }
                    row
                }
            }
        }
        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct CardHeader: View {
    let title: String
    var trailing = ""

    var body: some View {
        HStack {
            Text(title.uppercased())
            Spacer()
            Text(trailing.uppercased())
        }
        .font(.system(size: 13))
        .foregroundStyle(Card.label2)
        .padding(.horizontal, 4)
    }
}

extension View {
    func cardCell(min: CGFloat = Card.touch) -> some View {
        frame(maxWidth: .infinity, minHeight: min, alignment: .leading)
            .padding(.horizontal, 14)
    }

    func cardSurface() -> some View {
        environment(\.colorScheme, .light)
            .foregroundStyle(Color.primary)
            .tint(Card.blue)
            .background(Card.back)
    }
}
