import SwiftUI

extension Builder {
    public static let tabLinks = "links"
    public static let tabNetwork = "network"
    public static let tabNew = "new"

    public struct NewNode: Sendable, Hashable {
        public var center = ""
        public var at = Link.Angles(r: 1)
    }
}

extension Builder.Model {
    public var newCenter: String {
        nodes.contains(newNode.center) ? newNode.center : (nodes.first ?? "")
    }

    func newPolar(from c: Places.Place) -> Links.PolarCounts {
        let v = Links.refTurn(c.ref).rotate(frame.vec(1, newNode.at))
        return frame.gridAt(frame.at(c.polar).add(v))
    }

    public func newEdit(_ k: String, _ sign: Int, typed: Double? = nil) {
        var at = newNode.at
        let now: Double
        switch k {
        case Axis.phi:
            now = at.phi
        case Axis.theta:
            now = at.theta
        default:
            now = at.r
        }
        let next = typed ?? now + Double(sign)
        if k != Axis.r && !Builder.whole(next) {
            refused = "new node \(k == Axis.phi ? "φ" : "θ") \(Scenes.goV(next)): not a whole number of ticks, so it stays at \(Scenes.goV(now))"
            return
        }
        if k == Axis.r && next < 0 {
            refused = "new node r \(Scenes.goV(next)): it must not be below 0, so it stays at \(Scenes.goV(now))"
            return
        }
        switch k {
        case Axis.phi:
            at.phi = next
        case Axis.theta:
            at.theta = next
        default:
            at.r = next
        }
        newNode.at = at
    }

    public func addNode() {
        guard let reload, let node = scene.places[newCenter] else {
            return
        }
        Task {
            if let c = await node.read(), putNode(nextID, newPolar(from: c)) {
                reload {}
            }
        }
    }

    func putNode(_ id: String, _ at: Links.PolarCounts) -> Bool {
        if let why = Dispatch.refuseStructural(scene.path, kind: Dispatch.kindPhiTheta) {
            refused = why
            return false
        }
        write { try Package.put(Package.nodeFile(Package.dir(scene.path, steps.base), id), Dispatch.placed(at)) }
        return true
    }

    public func dropNode(_ id: String) {
        guard let reload else {
            return
        }
        if let why = Dispatch.refuseStructural(scene.path, kind: nil) {
            refused = why
            return
        }
        for l in all.values where l.from == id || l.to == id {
            unlink(l.from, l.to)
        }
        let base = Package.dir(scene.path, steps.base)
        reload { try Package.removeNode(base, id) }
    }
}

struct NewNodeCard: View {
    let model: Builder.Model

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NetworkCard.box("new node", "placed from a center node, as a link from it would be") {
                HStack(alignment: .top, spacing: 8) {
                    Text("center")
                        .font(.system(size: 16))
                        .frame(width: 64, alignment: .leading).frame(minHeight: Card.touch)
                    FlowChips(chips: model.nodes.map { id in
                        Chip(label: id, lit: id == model.newCenter) { model.newNode.center = id }
                    })
                }
                .cardCell()
                at("φ", "ticks from the center's reference", Axis.phi, model.newNode.at.phi)
                at("θ", "ticks from the center's reference", Axis.theta, model.newNode.at.theta)
                at("r", "units of ρ out from the center", Axis.r, model.newNode.at.r)
                Button("＋ add node") { model.addNode() }
                    .buttonStyle(CardPill(lit: true))
                    .cardCell()
            }
            NetworkCard.box("remove node", "removes the node and every link to or from it") {
                FlowChips(chips: model.nodes.map { id in
                    Chip(label: "✕ " + id, lit: false) { model.dropNode(id) }
                })
                .cardCell()
            }
        }
    }

    func at(_ label: String, _ note: String, _ k: String, _ v: Double) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 16, weight: .semibold))
                Text(note).font(.system(size: 13)).foregroundStyle(Card.label2)
            }
            Spacer()
            StepperCell(value: Builder.num(v), down: { model.newEdit(k, -1) }, up: { model.newEdit(k, 1) },
                        typed: { model.newEdit(k, 0, typed: $0) })
        }
        .cardCell(min: 56)
    }
}
