import SwiftUI

extension Builder {
    public static let linkChains = "chains"
    public static let linkStep = "step"
    static let linkSections = [linkChains, linkStep]

    static func linkSub(_ sec: String) -> String {
        sec == linkChains ? "one chain: its pairs in order · tap a pair to open or close it" : "step n turns pair n of every chain · tap a pair to set its turn"
    }

    public struct Lit: Sendable, Hashable {
        public var nodes: Set<String> = []
        public var links: Set<String> = []
    }
}

extension Builder.Model {
    var chainNames: [String] {
        linkPick == Builder.linkChains ? chains().map(\.name) : []
    }

    var chainChosen: Builder.Chain? {
        guard linkPick == Builder.linkChains else {
            return nil
        }
        let all = chains()
        return all.first { $0.name == chainItem } ?? all.first
    }

    var linkLit: (nodes: Set<String>, links: Set<String>) {
        let ls = linkPick == Builder.linkStep ? shownOrNil.map { pairsAt($0) } ?? [] : chainChosen?.links ?? []
        return (Set(ls.flatMap { [$0.from, $0.to] }), Set(ls.map(\.name)))
    }

    public var stageLit: Builder.Lit {
        guard panelShown else {
            return Builder.Lit()
        }
        let l: (nodes: Set<String>, links: Set<String>) = tab == Builder.tabLinks ? linkLit : tab == Builder.tabNetwork ? netLit : ([], [])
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
                    let step = model.linkPick == Builder.linkStep
                    let g = NetGraph(model: model, lit: step ? ([], []) : model.linkLit, paint: step ? model.stepPaint() : [:], turns: step ? model.stepTurns() : [:])
                    g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
                }
            }
            Picker("", selection: $model.linkPick) {
                ForEach(Builder.linkSections, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            if let c = model.chainChosen {
                ItemPicker(items: model.chainNames, pick: c.name) { model.chainItem = $0 }
            }
            Text(Builder.linkSub(model.linkPick))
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
        if model.linkPick == Builder.linkChains {
            if let c = model.chainChosen {
                LinkRows(model: model, chain: c)
            }
        } else {
            OpenStep(model: model)
        }
    }
}
