import SwiftUI

extension Builder {
    public static let netNodes = "nodes"
    public static let netMove = "move"
    public static let netNumbers = "numbers"
    static let netSections = [netNodes, netMove, netNumbers]

    static func netSub(_ sec: String) -> String {
        switch sec {
        case netNodes: "each node's reference Δφ and Δθ, which turn every link out of it"
        case netMove: "to any step; it runs while that step or one inside it is open"
        default: "each node's polar and ref, and each pair"
        }
    }
}

extension Builder.Cards {
    func netChosen(_ sec: String) -> String? {
        let p = netItem[sec]
        switch sec {
        case Builder.netNodes: return p.flatMap { model.node($0) != 0 ? $0 : nil } ?? model.firstNode
        case Builder.netMove:
            let l = model.firstLink
            return p.flatMap { model.exists(model.link($0)) ? $0 : nil } ?? (l == 0 ? nil : model.r.ref(l).name)
        default: return p ?? "nodes"
        }
    }

    var netLit: Builder.Lit {
        guard let p = netChosen(netPick) else {
            return Builder.Lit()
        }
        switch netPick {
        case Builder.netNodes: return Builder.Lit(nodes: [p])
        case Builder.netMove:
            let l = model.link(p), ends = model.r.ref(l)
            return Builder.Lit(nodes: [ends.from, ends.to], links: [l])
        default: return Builder.Lit()
        }
    }
}

struct NetworkHead: View {
    let model: Builder.Model
    @Environment(Builder.Cards.self) var cards
    @State var wide: CGFloat = 360

    var body: some View {
        @Bindable var cards = cards
        VStack(alignment: .leading, spacing: 10) {
            if NetGraph.shows(model) {
                CardGroup {
                    let g = NetGraph(model: model, lit: cards.netLit)
                    g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
                }
            }
            Picker("", selection: $cards.netPick) {
                ForEach(Builder.netSections, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            if let pick = cards.netChosen(cards.netPick) {
                ItemPicker(model: model, sec: cards.netPick, pick: pick) { cards.netItem[cards.netPick] = $0 }
            }
            Text(Builder.netSub(cards.netPick))
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
    }
}
