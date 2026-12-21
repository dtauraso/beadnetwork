import SwiftUI

extension Builder {
    public static let linkLinks = "links"
    public static let linkChains = "chains"
    public static let linkStep = "step"
    static let linkSections = [linkLinks, linkChains, linkStep]

    static func linkSub(_ sec: String) -> String {
        switch sec {
        case linkLinks: "one link: its row, and what this step turns it by"
        case linkChains: "one chain: its links in order · tap a link to open it under links"
        default: "press every link at once"
        }
    }

    public struct Lit: Sendable, Hashable {
        public var nodes: Set<String> = []
        public var links: Set<String> = []
    }
}

extension Builder.Model {
    func linkList(_ sec: String) -> [String] {
        switch sec {
        case Builder.linkLinks: links.map(\.name)
        case Builder.linkChains: chains().map(\.name)
        default: []
        }
    }

    func linkChosen(_ sec: String) -> String? {
        let list = linkList(sec)
        if let p = linkItem[sec], list.contains(p) {
            return p
        }
        return list.first
    }

    func pickLink(_ name: String) {
        linkItem[Builder.linkLinks] = name
        linkPick = Builder.linkLinks
    }

    var linkLit: (nodes: Set<String>, links: Set<String>) {
        guard let p = linkChosen(linkPick) else {
            return ([], [])
        }
        let ls = linkPick == Builder.linkLinks ? links.filter { $0.name == p } : chains().first { $0.name == p }?.links ?? []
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
            CardGroup {
                let g = NetGraph(model: model, lit: model.linkLit)
                g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
            }
            Picker("", selection: $model.linkPick) {
                ForEach(Builder.linkSections, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            let list = model.linkList(model.linkPick)
            if let pick = model.linkChosen(model.linkPick) {
                ItemPicker(items: list, pick: pick) { model.linkItem[model.linkPick] = $0 }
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
        let p = model.linkChosen(model.linkPick)
        switch model.linkPick {
        case Builder.linkLinks:
            if let p, let c = model.chains().first(where: { $0.links.contains { $0.name == p } }) {
                LinkRows(model: model, chain: c, only: p)
            }
        case Builder.linkChains:
            if let p, let c = model.chains().first(where: { $0.name == p }) {
                LinkRows(model: model, chain: c, only: nil)
            }
        default:
            OpenStep(model: model)
        }
    }
}
