import SwiftUI

struct OpenStep: View {
    let model: Builder.Model
    @Environment(Builder.Player.self) var player

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if model.steps.closed {
                Text("no step is open — tap one in the step tree")
                    .font(.system(size: 14))
                    .foregroundStyle(Card.label2)
            } else {
                presses(model.steps.shown)
            }
        }
    }

    func presses(_ step: Int) -> some View {
        let steps = model.steps, r = model.r, h = r.head(step), turns = r.isLeaf(step) && r[step, Line.turns.count] > 0
        return CardGroup {
            HStack(spacing: 10) {
                Text(steps.crumbs)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                Text(steps.stepHead(step))
                    .font(.system(size: 14))
                    .foregroundStyle(Card.label2)
                    .fixedSize()
            }
            .cardCell()
            if turns {
                PairTable.allHead(steps, step)
            }
            ForEach(Builder.axes, id: \.k) { a in
                HStack {
                    Text(a.label).font(.system(size: 16))
                    Spacer()
                    CardStepper(value: a.label + h.glyph(a.k), lit: h.isOn(a.k), tap: {
                        player.stop()
                        r.cycleLock(step, a.k)
                    }) {
                        player.stop()
                        model.pressAll(step, a.k, $0)
                    }
                }
                .cardCell()
            }
            HStack {
                Text("Repeat").font(.system(size: 16))
                Spacer()
                CardStepper(value: "×\(h.playScale)") { r.scaleBy(step, $0) }
            }
            .cardCell()
            if turns {
                PairTable(model: model, step: step)
            }
        }
    }
}
