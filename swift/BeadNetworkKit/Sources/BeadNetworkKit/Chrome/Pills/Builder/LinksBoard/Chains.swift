import SwiftUI

extension Builder {
    public struct Chain: Sendable, Hashable, Identifiable {
        public var links: [Link.Link]

        public var id: String { links.first?.name ?? "" }
        public var last: Link.Link? { links.last }
        public var title: String { "chain " + ([links.first?.from ?? ""] + links.map(\.to)).joined(separator: " → ") }
        public var name: String { ([links.first?.from ?? ""] + links.map(\.to)).joined(separator: "→") }
    }
}

extension Builder.Model {
    public func chains() -> [Builder.Chain] {
        let byName = Dictionary(links.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        var down: [String: [Link.Link]] = [:]
        for l in links {
            down[l.name] = l.nextNames.compactMap { byName[$0] }
        }
        let later = Set(down.values.flatMap { $0.map(\.name) })
        var out: [Builder.Chain] = []
        var todo = links.filter { !later.contains($0.name) }
        var at = 0
        while at < todo.count {
            var l = todo[at]
            at += 1
            var c = [l]
            while let next = down[l.name], let first = next.first, !c.contains(first) {
                todo.append(contentsOf: next.dropFirst())
                l = first
                c.append(l)
            }
            out.append(Builder.Chain(links: c))
        }
        return out
    }

    public var nextID: String {
        String((nodes.compactMap { Int($0) }.max() ?? 0) + 1)
    }

    func chainLink(from l: Link.Link, to id: String) -> Link.Link {
        let s = Link.shownS(self.s)
        let at = newNode.at
        func n(_ v: Double) -> Int { Int((v * Double(s)).rounded()) }
        return Link.Link(from: l.to, to: id, delta: Link.Sum(phi: n(at.phi), theta: n(at.theta), r: n(at.r), s: s), place: l.place + 1)
    }

    public func chain(from l: Link.Link) {
        guard let reload, let bp = polars[l.to] else {
            return
        }
        if let to = tailTarget(l) {
            chainExisting(l, to)
            return
        }
        let link = chainLink(from: l, to: nextID)
        let c = frame.gridAt(frame.at(bp).add(frame.linkVec(link, Links.refTurn(ref(l.to)))))
        if let why = Dispatch.addChainNode(scene.live, top: scene.top, at: c, linkAt: holders[l.name] ?? steps.base, link: link, after: l.from) {
            refused = why
            return
        }
        tail = nil
        tailTo = nil
        reload()
    }

    public func chainCandidates(_ l: Link.Link) -> [Link.Link] {
        links.filter { u in
            u.to == l.from && u.name != l.name && !u.next.contains(l.to) && !after(l).contains(u.name)
        }
    }

    func after(_ l: Link.Link) -> Set<String> {
        var out: Set<String> = [l.name], todo = [l]
        while let at = todo.popLast() {
            for n in at.nextNames where !out.contains(n) {
                out.insert(n)
                if let next = links.first(where: { $0.name == n }) {
                    todo.append(next)
                }
            }
        }
        return out
    }

    public func chainTo(_ l: Link.Link, _ up: Link.Link) {
        guard let reload else {
            return
        }
        if let why = Dispatch.chainLink(scene.live, at: holders[l.name] ?? steps.base, l, to: up) {
            refused = why
            return
        }
        reload()
    }
}

struct ChainTo: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        let ups = model.chainCandidates(link)
        if !ups.isEmpty {
            FlowChips(chips: ups.map { u in
                Chip(label: "chain to " + u.from + " → " + u.to, lit: false) { model.chainTo(link, u) }
            })
            .cardCell()
        }
    }
}

struct ChainTail: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        if model.tail == link.name {
            draft
        } else {
            HStack(spacing: 10) {
                Text("＋ from \(link.to)").font(.system(size: 16, weight: .semibold)).foregroundStyle(Card.blue)
                Text("a new or existing node after \(link.to)").font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            .contentShape(Rectangle())
            .onTapGesture { model.tail = link.name }
        }
    }

    var draft: some View {
        let to = model.tailTarget(link)
        let end = to ?? model.nextID
        return VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("\(link.to) → \(end)").font(.system(size: 16, weight: .semibold))
                Text(to == nil ? "new node, placed from \(link.to)" : model.links.contains { $0.from == end } ? "\(end) stays; \(link.to) turns to reach it" : "\(end) moves to where the link puts it")
                    .font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            ChainTargets(model: model, link: link)
            step("φ", Axis.phi, model.newNode.at.phi)
            step("θ", Axis.theta, model.newNode.at.theta)
            step("r", Axis.r, model.newNode.at.r)
            HStack(spacing: 10) {
                Spacer(minLength: 0)
                Button("Cancel") {
                    model.tail = nil
                    model.tailTo = nil
                }.buttonStyle(CardPill(lit: false))
                Button("Add \(link.to) → \(end)") { model.chain(from: link) }.buttonStyle(CardPill(lit: true))
            }
            .cardCell()
        }
    }

    func step(_ label: String, _ k: String, _ v: Double) -> some View {
        HStack {
            Text(label).font(.system(size: 16))
            Spacer()
            StepperCell(value: Builder.num(v), down: { model.newEdit(k, -1) }, up: { model.newEdit(k, 1) },
                        typed: { model.newEdit(k, 0, typed: $0) })
        }
        .cardCell()
    }
}
