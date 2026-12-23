import SwiftUI

struct StepPairChip: View {
    let model: Builder.Model
    let link: Link.Link
    let colour: Color
    @State var shown = false

    var body: some View {
        Button {
            shown = true
        } label: {
            PairChip(link: link, colour: colour)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $shown) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(link.from + " → " + link.to).font(.system(size: 17, weight: .semibold))
                    CardGroup {
                        ChainTo(model: model, link: link)
                        ChainTail(model: model, link: link)
                    }
                }
                .padding(14)
            }
            .frame(width: 380)
            .frame(minHeight: 160)
        }
    }
}
