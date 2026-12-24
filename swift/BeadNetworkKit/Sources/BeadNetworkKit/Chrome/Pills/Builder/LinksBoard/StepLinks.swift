import SwiftUI

extension Builder.Model {
    func connect(_ from: String, _ to: String, after up: Package.LinkRef?, in step: [Int]) {
        var l = Link.Link(from: from, to: to)
        l.setS(Link.shownS(self.s))
        scene.live.edit { $0.link(l, after: up, in: step, base: steps.base) }
        rereadSteps()
    }

    public func unlink(_ from: String, _ to: String) {
        removeEdges { $0.from == from && $0.to == to }
        open.remove(from + "→" + to)
        quietStop(from + "→" + to)
        scene.live.edit { $0.unlink(from, to, near: full(steps.level)) }
        rereadSteps()
    }

    func chips(_ a: String, after l: Link.Link? = nil, in step: [Int]) -> [Chip] {
        let up = l.map { Package.LinkRef(from: $0.from, to: $0.to) }
        let on = up.map { doc.followers($0, near: step) } ?? doc.turns(step)
        return nodes.filter { $0 != a }.compactMap { b in
            let ref = Package.LinkRef(from: a, to: b)
            if on.contains(ref) {
                return Chip(label: b, lit: true) { self.unlink(a, b) }
            }
            if let up, doc.chain(after: ref, near: step).contains(up) {
                return nil
            }
            return Chip(label: "＋" + b, lit: false) { self.connect(a, b, after: up, in: step) }
        }
    }
}

struct LinkRow: View {
    let label: String
    let chips: [Chip]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.system(size: 16, weight: .semibold))
                .frame(minWidth: 48, alignment: .leading).frame(minHeight: Card.touch)
            FlowChips(chips: chips)
        }
        .cardCell()
    }
}

struct NewLink: View {
    let model: Builder.Model
    let path: [Int]
    @State var start = ""

    var body: some View {
        let from = model.nodes.contains(start) ? start : model.nodes.first ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Text("in this step").font(.system(size: 13)).foregroundStyle(Card.label2).padding(.horizontal, 4)
            CardGroup {
                if model.nodes.count < 2 {
                    Text("A link needs two nodes.").font(.system(size: 16)).cardCell()
                } else {
                    LinkRow(label: "from", chips: model.nodes.map { id in
                        Chip(label: id, lit: id == from) { start = id }
                    })
                    LinkRow(label: from + " →", chips: model.chips(from, in: path))
                }
            }
        }
    }
}
