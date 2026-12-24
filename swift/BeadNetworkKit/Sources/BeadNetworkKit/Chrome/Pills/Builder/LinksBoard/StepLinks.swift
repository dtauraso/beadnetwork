import SwiftUI

extension Builder.Model {
    public func connect(_ from: String, _ to: String, in step: [Int]) {
        if doc.found(from, to, near: step) == nil {
            startPair(from, to)
        }
        scene.live.edit { $0.turn(Package.LinkRef(from: from, to: to), in: step) }
        rereadSteps()
    }

    public func unlink(_ from: String, _ to: String) {
        removeEdges { $0.from == from && $0.to == to }
        open.remove(from + "→" + to)
        if pairs[from + "→" + to] == nil {
            scene.live.edit { $0.unlink(from, to, near: full(steps.level)) }
        }
        stopPair(from, to)
    }

    func chips(_ a: String, in step: [Int]) -> [Chip] {
        let on = doc.turns(step)
        return nodes.filter { $0 != a }.map { b in
            on.contains(Package.LinkRef(from: a, to: b))
                ? Chip(label: b, lit: true) { self.unlink(a, b) }
                : Chip(label: "＋" + b, lit: false) { self.connect(a, b, in: step) }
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
