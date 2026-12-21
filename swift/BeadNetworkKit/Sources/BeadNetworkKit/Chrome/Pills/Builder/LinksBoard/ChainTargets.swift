import SwiftUI

extension Builder.Model {
    public func tailTargets(_ l: Link.Link) -> [String] {
        nodes.filter { id in id != l.to && !links.contains { $0.from == l.to && $0.to == id } }
    }

    public func tailTarget(_ l: Link.Link) -> String? {
        tailTo.flatMap { tailTargets(l).contains($0) ? $0 : nil }
    }

    func chainExisting(_ l: Link.Link, _ to: String) {
        guard let ap = polars[l.to], let bp = polars[to] else {
            return
        }
        var link = chainLink(from: l, to: to)
        let next = links.contains(where: { $0.from == to })
        if next {
            let s = link.delta.per, n = LinkSpace.turnTicks * s
            guard let m = frame.aim(from: ap, to: bp, ref: ref(l.to), s: s) else {
                refused = "\(link.name): \(l.to) and \(to) are at the same place, so no φ θ points from one to the other"
                return
            }
            guard m.whole else {
                func shown(_ v: Double) -> String { String(format: "%.2f", v) }
                refused = "\(link.name): \(to) feeds other pairs, so it stays where it is. To reach it from \(l.to) as \(l.to)'s ref stands, this link would need φ \(shown(m.phi)) and θ \(shown(m.theta)) of the \(n) ticks in a turn at s \(s), and those are not whole ticks, so the link is not made"
                return
            }
            link.delta.phi = Int(m.phi.rounded()) % n
            link.delta.theta = Int(m.theta.rounded()) % n
            link.delta.r = Int(m.r.rounded())
        }
        if let why = Dispatch.addChainLink(scene.live, top: scene.top, linkAt: holders[l.name] ?? steps.base, link: link, after: l.from) {
            refused = why
            return
        }
        tail = nil
        tailTo = nil
        syncPairs()
        if !next {
            pairs[link.name]?.send(.apply)
        }
        Task { await refresh() }
    }
}

struct ChainTargets: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        let to = model.tailTarget(link)
        HStack(alignment: .top, spacing: 8) {
            Text("to")
                .font(.system(size: 16))
                .frame(width: 32, alignment: .leading).frame(minHeight: Card.touch)
            FlowChips(chips: [Chip(label: "new \(model.nextID)", lit: to == nil) { model.tailTo = nil }]
                + model.tailTargets(link).map { id in
                    Chip(label: id, lit: to == id) { model.tailTo = id }
                })
            Spacer(minLength: 0)
        }
        .cardCell()
    }
}
