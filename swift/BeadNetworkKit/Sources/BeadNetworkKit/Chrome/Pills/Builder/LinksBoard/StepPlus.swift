import SwiftUI

struct StepPlus: View {
    let model: Builder.Model
    let path: [Int]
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
            let n = path.last ?? 1
            let ps = path.isEmpty
                ? model.scene.live.byPlace.keys.sorted().flatMap { model.pairsAt($0, []) }
                : model.pairsAt(n, Array(path.dropFirst(model.steps.base.count).dropLast()))
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if ps.isEmpty {
                        Text("no pair: no chain has a pair \(n)").font(.system(size: 14)).foregroundStyle(Card.label2)
                    }
                    ForEach(ps, id: \.name) { l in
                        VStack(alignment: .leading, spacing: 6) {
                            PairChip(link: l, colour: Builder.stepColour(l.place))
                            CardGroup {
                                LinkRow(label: l.to + " →", chips: model.nextChips(l))
                                ChainTail(model: model, link: l)
                            }
                        }
                    }
                    if model.startsChains(path) {
                        NewChain(model: model)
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
