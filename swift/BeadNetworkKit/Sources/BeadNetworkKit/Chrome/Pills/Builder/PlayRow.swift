import SwiftUI

struct PlayRow: View {
    let model: Builder.Model

    var body: some View {
        HStack(spacing: 8) {
            Text("played ×\(model.played)")
                .font(.system(size: 14).monospacedDigit())
                .foregroundStyle(Card.label2)
            Spacer(minLength: 0)
            Button("↺ reset") { model.reset() }
                .buttonStyle(CardPill(lit: false))
                .disabled(model.played == 0)
                .opacity(model.played == 0 ? 0.4 : 1)
            Button("▶ play") { model.play() }
                .buttonStyle(CardPill(lit: true))
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.vertical, 6)
    }
}

struct NowNext: View {
    let model: Builder.Model
    let turn: Int

    static let col: CGFloat = 54

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ForEach(Builder.axes, id: \.k) { Text($0.label).frame(width: Self.col, alignment: .trailing) }
            }
            .font(.system(size: 13))
            .foregroundStyle(Card.label2)
            row("now", model.next(turn, times: 0).dir())
            row("next", model.next(turn).dir())
        }
    }

    func row(_ name: String, _ v: Link.Angles) -> some View {
        HStack(spacing: 0) {
            Text(name)
            Spacer(minLength: 0)
            ForEach(Array([v.phi, v.theta, v.r].enumerated()), id: \.offset) { _, n in
                Text(Builder.num(n)).monospacedDigit().frame(width: Self.col, alignment: .trailing)
            }
        }
        .font(.system(size: 15))
        .frame(minHeight: 28)
    }
}
