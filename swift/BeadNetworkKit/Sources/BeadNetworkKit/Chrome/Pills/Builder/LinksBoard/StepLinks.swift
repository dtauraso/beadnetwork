import SwiftUI

extension Builder.Model {
    public func connect(_ from: String, _ to: String, after up: Link.Link? = nil) {
        guard let up else {
            startPair(from, to)
            return
        }
        var l = Link.Link(from: from, to: to)
        l.setS(Link.shownS(self.s))
        let at = doc.found(up.from, up.to, near: full(steps.level)) ?? steps.base
        if let why = Dispatch.chainLink(scene.live, at: at, l, to: up) {
            refused = why
            return
        }
        syncPairs()
    }

    public func unlink(_ from: String, _ to: String) {
        removeEdges { $0.from == from && $0.to == to }
        open.remove(from + "→" + to)
        if pairs[from + "→" + to] == nil {
            scene.live.edit { $0.unlink(from, to, near: full(steps.level)) }
        }
        stopPair(from, to)
    }

    func before(_ l: Link.Link) -> Set<String> {
        var out: Set<String> = [l.name], at = l
        while let up = (scene.live.byPlace[at.place - 1] ?? []).filter({ $0.to == at.from && inLevel($0.at, steps.base) })
            .compactMap(link).first(where: { $0.next.contains(at.to) }), out.insert(up.name).inserted {
            at = up
        }
        return out
    }

    func nextChips(_ up: Link.Link) -> [Chip] {
        let a = up.to, past = before(up)
        return nodes.filter { $0 != a && !past.contains(a + "→" + $0) }.map { b in
            up.next.contains(b)
                ? Chip(label: b, lit: true) { self.unlink(a, b) }
                : Chip(label: "＋" + b, lit: false) { self.connect(a, b, after: up) }
        }
    }

    func startChips(_ a: String) -> [Chip] {
        var held: [String: Int] = [:]
        for (n, ps) in scene.live.byPlace {
            for p in ps where p.from == a && inLevel(p.at, steps.base) {
                held[p.to] = n
            }
        }
        return nodes.filter { $0 != a && held[$0, default: 1] == 1 }.map { b in
            held[b] != nil
                ? Chip(label: b, lit: true) { self.unlink(a, b) }
                : Chip(label: "＋" + b, lit: false) { self.connect(a, b) }
        }
    }

    func startsChains(_ path: [Int]) -> Bool {
        path == steps.base
            ? doc.numbers(path).isEmpty
            : path.starts(with: steps.base) && path.last == 1 && doc.numbers(path).isEmpty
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

struct NewChain: View {
    let model: Builder.Model
    @State var start = ""

    var body: some View {
        let from = model.nodes.contains(start) ? start : model.nodes.first ?? ""
        let to = model.startChips(from)
        VStack(alignment: .leading, spacing: 6) {
            Text("new chain").font(.system(size: 13)).foregroundStyle(Card.label2).padding(.horizontal, 4)
            CardGroup {
                if model.nodes.count < 2 {
                    Text("A link needs two nodes.").font(.system(size: 16)).cardCell()
                } else {
                    LinkRow(label: "from", chips: model.nodes.map { id in
                        Chip(label: id, lit: id == from) { start = id }
                    })
                    if to.isEmpty {
                        Text("every link from \(from) already follows another").font(.system(size: 14)).foregroundStyle(Card.label2).cardCell()
                    } else {
                        LinkRow(label: from + " →", chips: to)
                    }
                }
            }
        }
    }
}
