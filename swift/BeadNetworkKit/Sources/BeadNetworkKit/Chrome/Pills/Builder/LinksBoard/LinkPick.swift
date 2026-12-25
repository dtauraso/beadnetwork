import SwiftUI

extension Builder {
    static let linkSub = "a step turns the links in it · tap a pair to set its turn"

    public struct Lit: Sendable, Hashable {
        public var nodes: Set<String> = []
        public var links: Set<String> = []
    }
}

extension Builder.Model {
    var linkLit: (nodes: Set<String>, links: Set<String>) {
        let ls = (steps.shownOrNil.map { r.all($0, .turns) } ?? []).map { r.ref(r[$0, Line.uses.owner]) }
        return (Set(ls.flatMap { [$0.from, $0.to] }), Set(ls.map(\.name)))
    }
}

extension Builder.Cards {
    var stageLit: Builder.Lit {
        guard panelShown else {
            return Builder.Lit()
        }
        let l: (nodes: Set<String>, links: Set<String>) = tab == Builder.tabLinks ? model.linkLit : tab == Builder.tabNetwork ? netLit : ([], [])
        return Builder.Lit(nodes: l.nodes, links: l.links)
    }
}

struct LinksHead: View {
    @Bindable var model: Builder.Model
    @State var wide: CGFloat = 360

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if NetGraph.shows(model) {
                CardGroup {
                    let g = NetGraph(model: model, lit: ([], []), paint: model.stepPaint(), turns: model.stepTurns())
                    g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
                }
            }
            Text(Builder.linkSub)
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
    }
}

struct LinkFold: View {
    let model: Builder.Model

    var body: some View {
        OpenStep(model: model)
    }
}
