import SwiftUI

extension Builder.Model {
    func connect(_ a: Int, _ b: Int, after up: Int, from step: Int) {
        var to = up == 0 ? step : steps.next(step)
        let name = r.text(a) + "→" + r.text(b)
        if overCap(name, a, b, in: to) {
            return
        }
        if to == 0 {
            to = r.addStep(after: r[r.up(step), Line.steps.last])
            steps.shape += 1
        }
        var l = named[name] ?? 0
        if l == 0 {
            l = r.addLink(a, b, home: steps.top, Package.Index(r: 2 * sceneS), s: sceneS)
            named[name] = l
            startPair(l)
        }
        link(l, after: up, in: to)
    }

    func unlink(_ l: Int) {
        let was = r.all(l, .uses).map { r[$0, Line.turns.owner] }
        stopPair(l)
        r.dropLink(l)
        for s in was.reversed() where s != 0 {
            dropEmpty(s)
        }
    }

    func chips(_ a: Int, after up: Int = 0, from step: Int) -> [Chip] {
        let to = up == 0 ? step : steps.next(step)
        return nodes.compactMap { id in
            let b = at[id]!
            if b == a {
                return nil
            }
            let l = named[r.text(a) + "→" + id] ?? 0
            if l != 0, up == 0 ? turn(l, in: step) != 0 : r[l, Line.followers.owner] == up {
                return Chip(label: id, lit: true) { self.unlink(l) }
            }
            if up != 0 && l != 0 && leads(l, to: up) || refuses(a, b, after: up, in: to) {
                return nil
            }
            return Chip(label: "＋" + id, lit: false) { self.connect(a, b, after: up, from: step) }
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
    let step: Int
    @State var start = ""

    var body: some View {
        let from = model.at[start] != nil ? start : model.nodes.first ?? ""
        VStack(alignment: .leading, spacing: 6) {
            Text("in this step").font(.system(size: 13)).foregroundStyle(Card.label2).padding(.horizontal, 4)
            CardGroup {
                if model.nodes.count < 2 {
                    Text("A link needs two nodes.").font(.system(size: 16)).cardCell()
                } else {
                    LinkRow(label: "from", chips: model.nodes.map { id in
                        Chip(label: id, lit: id == from) { start = id }
                    })
                    LinkRow(label: from + " →", chips: model.chips(model.at[from]!, from: step))
                }
            }
        }
    }
}
