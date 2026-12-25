import SwiftUI

extension Builder {
    static let linkSub = "a step turns the links in it · tap a pair to set its turn"

    public struct Lit: Sendable, Hashable {
        public var nodes: Set<String> = []
        public var links: Set<Int> = []
    }
}

extension Builder.Model {
    var linkLit: Builder.Lit {
        var out = Builder.Lit()
        if let s = steps.shownOrNil {
            r.each(s, .turns) { t in
                let l = r[t, Line.uses.owner], ends = r.ref(l)
                out.links.insert(l)
                out.nodes.formUnion([ends.from, ends.to])
            }
        }
        return out
    }
}

extension Builder.Cards {
    var stageLit: Builder.Lit {
        guard panelShown else {
            return Builder.Lit()
        }
        return tab == Builder.tabLinks ? model.linkLit : tab == Builder.tabNetwork ? netLit : Builder.Lit()
    }
}

struct LinksHead: View {
    @Bindable var model: Builder.Model
    @State var wide: CGFloat = 360

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if NetGraph.shows(model) {
                CardGroup {
                    let g = NetGraph(model: model, paint: model.stepPaint(), turns: model.stepTurns())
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
