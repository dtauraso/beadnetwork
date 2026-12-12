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

    public func newPlace() -> Links.Place {
        let id = newCenter
        let v = Links.refTurn(node(id).ref).rotate(frame.vec(1, newNode.at))
        return frame.gridAt(frame.at(places[id] ?? Links.Place()).add(v))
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
        guard let reload, !nodes.isEmpty else {
            return
        }
        if let why = Dispatch.addLinkNode(scene.live, top: scene.top, at: newPlace()) {
            refused = why
            return
        }
        reload()
    }

    public func dropNode(_ id: String) {
        guard let reload else {
            return
        }
        if let why = Dispatch.removeLinkNode(scene.live, top: scene.top, id) {
            refused = why
            return
        }
        removeEdges { $0.from == id || $0.to == id }
        reload()
    }
}

struct NewNodeCard: View {
    let model: Builder.Model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NetworkCard.box("new node", "placed from a center node, as a link from it would be") {
                HStack(alignment: .top, spacing: 6) {
                    Text("center").foregroundStyle(Board.mute).frame(width: 56, alignment: .leading)
                    FlowChips(chips: model.nodes.map { id in
                        Chip(label: id, lit: id == model.newCenter) { model.newNode.center = id }
                    })
                }
                VStack(alignment: .leading, spacing: 6) {
                    at("φ", "ticks from the center node's reference", Axis.phi, model.newNode.at.phi)
                    at("θ", "ticks from the center node's reference", Axis.theta, model.newNode.at.theta)
                    at("r", "units of ρ out from the center node", Axis.r, model.newNode.at.r)
                }
                FlowChips(chips: [Chip(label: "＋ add node", lit: true) { model.addNode() }])
            }
            NetworkCard.box("remove node", "removes the node and every link to or from it") {
                FlowChips(chips: model.nodes.map { id in
                    Chip(label: "✕ " + id, lit: false) { model.dropNode(id) }
                })
            }
        }
    }

    func at(_ label: String, _ note: String, _ k: String, _ v: Double) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.system(size: Board.px, weight: .bold)).frame(width: 24, alignment: .leading)
            StepperCell(value: Builder.num(v), down: { model.newEdit(k, -1) }, up: { model.newEdit(k, 1) },
                        typed: { model.newEdit(k, 0, typed: $0) })
            Text(note).font(.system(size: Board.smallPx)).foregroundStyle(Board.mute).padding(.leading, 6)
        }
    }
}
