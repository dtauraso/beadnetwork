import SwiftUI

extension Builder.Model {
    func connect(_ from: String, _ to: String, after up: Package.LinkRef?, in step: [Int]) {
        var l = Link.Link(from: from, to: to)
        l.setS(Link.shownS(self.s))
        if overCap(l.ref, in: step) {
            return
        }
        let was = steps.stepsTurning(l.ref)
        link(l, after: up, in: step)
        steps.dropEmpty(was)
        steps.rereadSteps()
    }

    func unlink(_ refs: [Package.LinkRef]) {
        let was = Set(refs.flatMap(steps.stepsTurning))
        for ref in refs {
            pairs[ref.name]?.send(.remove)
            pairs[ref.name]?.stop()
            pairs[ref.name] = nil
            detach(ref)
            forget(ref.name)
        }
        steps.dropEmpty(Array(was))
        steps.rereadSteps()
    }

    func linksIn(_ step: [Int]) -> [Link.Link] {
        steps.doc.turns(step).compactMap { all[$0.name] ?? (steps.crosses(step) ? Link.Link(from: $0.from, to: $0.to) : nil) }
    }

    func chips(_ a: String, after l: Link.Link? = nil, in step: [Int]) -> [Chip] {
        let up = l?.ref
        let on = up.map(followers) ?? steps.doc.turns(step)
        return nodes.filter { $0 != a }.compactMap { b in
            let ref = Package.LinkRef(from: a, to: b)
            if on.contains(ref) {
                return Chip(label: b, lit: true) { self.unlink([ref]) }
            }
            if let up, chain(after: ref).contains(up) {
                return nil
            }
            if refuses(ref, after: up.map { [$0] } ?? on, in: step) {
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
