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
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if model.steps.crosses(path) || !model.steps.doc.numbers(path).isEmpty {
                        Text(model.steps.crosses(path) ? "open this step first to change its links" : "its inner steps hold the links")
                            .font(.system(size: 14)).foregroundStyle(Card.label2)
                    } else {
                        ForEach(model.linksIn(path), id: \.name) { l in
                            VStack(alignment: .leading, spacing: 6) {
                                PairChip(link: l, colour: Builder.stepColour(path.last ?? 1))
                                CardGroup {
                                    LinkRow(label: l.to + " →", chips: model.chips(l.to, after: l, in: model.steps.doc.step(path, by: 1)))
                                    ChainTail(model: model, link: l, path: path)
                                }
                            }
                        }
                        NewLink(model: model, path: path)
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
