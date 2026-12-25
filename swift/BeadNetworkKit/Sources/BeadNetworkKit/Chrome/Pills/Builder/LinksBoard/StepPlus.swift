import SwiftUI

struct StepPlus: View {
    let model: Builder.Model
    let step: Int
    let n: Int
    @State var shown = false

    var body: some View {
        Button {
            shown = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Card.blue)
                .frame(width: Card.touch, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $shown) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    let crosses = model.steps.crosses(step)
                    if crosses || !model.r.isLeaf(step) {
                        Text(crosses ? "open this step first to change its links" : "its inner steps hold the links")
                            .font(.system(size: 14)).foregroundStyle(Card.label2)
                    } else {
                        ForEach(model.r.all(step, .turns), id: \.self) { t in
                            let l = model.r[t, Line.uses.owner], ref = model.r.ref(l)
                            VStack(alignment: .leading, spacing: 6) {
                                PairChip(link: ref, colour: Builder.stepColour(n))
                                CardGroup {
                                    LinkRow(model: model, label: ref.to + " →") { model.chip(model.r.to(l), $0, after: l, from: step) }
                                    ChainTail(model: model, link: l, ref: ref, step: step)
                                }
                            }
                        }
                        NewLink(model: model, step: step)
                    }
                }
                .padding(14)
            }
            .frame(width: 380)
            .frame(minHeight: 160, maxHeight: 560)
            .presentationBackground(Card.back)
        }
    }
}
