import SwiftUI

extension Builder {
    public static let tabLinks = "links"
    public static let tabNew = "new"

    public struct NewNode: Sendable, Hashable {
        public var center = ""
        public var at = Link.Angles(r: 1)
    }
}

extension Builder.Cards {
    var newCenter: String {
        model.node(newNode.center) != 0 ? newNode.center : (model.firstNode ?? "")
    }

    func newEdit(_ k: String, _ sign: Int, typed: Double? = nil) {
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
            model.steps.refused = "new node \(k == Axis.phi ? "φ" : "θ") \(Scenes.goV(next)): not a whole number of ticks, so it stays at \(Scenes.goV(now))"
            return
        }
        if k == Axis.r && next < 0 {
            model.steps.refused = "new node r \(Scenes.goV(next)): it must not be below 0, so it stays at \(Scenes.goV(now))"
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
}

extension Builder.Model {
    func newPolar(from c: Places.Place, _ at: Link.Angles) -> Links.PolarCounts {
        let v = Links.refTurn(c.ref).rotate(frame.vec(1, at))
        return frame.gridAt(frame.at(c.polar).add(v))
    }

    public func addNode(from center: String, _ at: Link.Angles) {
        guard let node = liveNode(node(center)) else {
            return
        }
        Task {
            if let c = await node.read() {
                _ = putNode(newPolar(from: c, at))
            }
        }
    }

    func putNode(_ at: Links.PolarCounts) -> Int? {
        if let why = Dispatch.refuseStructural(scene.path, kind: Dispatch.kindPhiTheta) {
            steps.refused = why
            return nil
        }
        let n = r.make(.node), id = nextID, p = Places.Place(id: id, polar: at, ref: Links.Ref(s: sceneS))
        _ = r.setText(n, id)
        r.setPlace(n, p)
        r.append(n, .nodes, to: steps.top)
        r[steps.top, Field.Step.nodeMade] += 1
        r.seatNode(n)
        stage?.added(id)
        return n
    }

    public func dropNode(_ id: String) {
        let n = node(id)
        if n == 0 {
            return
        }
        if let why = Dispatch.refuseStructural(scene.path, kind: nil) {
            steps.refused = why
            return
        }
        let r = r
        r.each(n, .out, unlink)
        r.each(n, .into, unlink)
        stage?.removed(id)
        scene.running.nodes.removeValue(forKey: n)?.handle.stop()
        r.dropNode(n)
    }
}

struct NewNodeCard: View {
    let model: Builder.Model
    @Environment(Builder.Cards.self) var cards

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            box("new node", "placed from a center node, as a link from it would be") {
                HStack(alignment: .top, spacing: 8) {
                    Text("center")
                        .font(.system(size: 16))
                        .frame(width: 64, alignment: .leading).frame(minHeight: Card.touch)
                    NodeStrip(model: model) { n in
                        let id = model.r.text(n)
                        return Chip(label: id, lit: id == cards.newCenter) { cards.newNode.center = id }
                    }
                }
                .cardCell()
                at("φ", "ticks from the center's reference", Axis.phi, cards.newNode.at.phi)
                at("θ", "ticks from the center's reference", Axis.theta, cards.newNode.at.theta)
                at("r", "units of ρ out from the center", Axis.r, cards.newNode.at.r)
                Button("＋ add node") { model.addNode(from: cards.newCenter, cards.newNode.at) }
                    .buttonStyle(CardPill(lit: true))
                    .cardCell()
            }
            box("remove node", "removes the node and every link to or from it") {
                NodeStrip(model: model) { n in
                    let id = model.r.text(n)
                    return Chip(label: "✕ " + id, lit: false) { model.dropNode(id) }
                }
                .cardCell()
            }
        }
    }

    func box<C: View>(_ title: String, _ sub: String, @ViewBuilder _ body: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: title)
            Text(sub)
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .padding(.horizontal, 4)
            CardGroup {
                body()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func at(_ label: String, _ note: String, _ k: String, _ v: Double) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 16, weight: .semibold))
                Text(note).font(.system(size: 13)).foregroundStyle(Card.label2)
            }
            Spacer()
            StepperCell(value: Builder.num(v), down: { cards.newEdit(k, -1) }, up: { cards.newEdit(k, 1) },
                        typed: { cards.newEdit(k, 0, typed: $0) })
        }
        .cardCell(min: 56)
    }
}
