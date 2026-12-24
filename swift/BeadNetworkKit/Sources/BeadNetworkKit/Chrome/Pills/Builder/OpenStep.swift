import SwiftUI

extension Builder.Model {
    var crumbs: String {
        let p = openPath
        return p.indices.map { i in
            StepStore.label(doc.step(Array(p.prefix(i + 1))), p[i])
        }.joined(separator: " / ")
    }

    func stepHead(_ step: Int) -> String {
        if stepIsParent(step) {
            return "its inner steps turn the pairs"
        }
        let n = pairCount(step)
        return n == 0 ? "no links in this step" : "turns \(n) pair\(n == 1 ? "" : "s")"
    }
}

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
                presses(model.stepShown)
            }
        }
    }

    func presses(_ step: Int) -> some View {
        let st = model.headOf(step)
        return CardGroup {
            HStack(spacing: 10) {
                Text(model.crumbs.isEmpty ? "step" : model.crumbs)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                Text(model.stepHead(step))
                    .font(.system(size: 14))
                    .foregroundStyle(Card.label2)
                    .fixedSize()
            }
            .cardCell()
            if !model.stepIsParent(step) && model.pairCount(step) > 0 {
                PairTable.allHead(model, step)
            }
            ForEach(Builder.axes, id: \.k) { a in
                HStack {
                    Text(a.label).font(.system(size: 16))
                    Spacer()
                    CardStepper(value: a.label + model.lockGlyph(step, a.k), lit: st.isOn(a.k), tap: {
                        player.stop()
                        model.cycleLock(step, a.k)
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
                CardStepper(value: "×\(st.playScale)") { model.scaleBy(step, $0) }
            }
            .cardCell()
            if !model.stepIsParent(step) && model.pairCount(step) > 0 {
                PairTable(model: model, step: step)
            }
        }
    }
}
