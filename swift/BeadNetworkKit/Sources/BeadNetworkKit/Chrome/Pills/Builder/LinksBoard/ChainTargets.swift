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
        var fit: Links.Ref?
        if links.contains(where: { $0.from == to }) {
            guard let f = frame.fit(link, from: ap, to: bp, near: ref(l.to)) else {
                refused = "\(link.name): \(to) feeds other nodes, so it stays, and no turn of \(l.to) points this link's φ θ at it; change the draft's φ or θ"
                return
            }
            link.delta.r = f.r
            fit = f.ref
        }
        if let why = Dispatch.addChainLink(scene.live, top: scene.top, linkAt: holders[l.name] ?? steps.base, link: link) {
            refused = why
            return
        }
        tail = nil
        tailTo = nil
        syncPairs()
        if let fit {
            sendRef(l.to, Links.SetRef(k: Axis.phi, v: fit.phi))
            sendRef(l.to, Links.SetRef(k: Axis.theta, v: fit.theta))
        } else {
            pairs[link.name]?.send(.from(ap, round: ""))
            Task { await refresh() }
        }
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
