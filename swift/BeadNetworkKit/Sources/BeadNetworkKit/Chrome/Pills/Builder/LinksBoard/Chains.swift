import SwiftUI

extension Builder.Model {
    func chain(after l: Int, _ at: Link.Angles, from step: Int) {
        guard let node = scene.places[r.to(l)] else {
            return
        }
        let from = r.to(l), next = steps.next(step), ref = "\(r.text(from))→\(nextID)"
        if next != 0 {
            if r.all(next, .turns).contains(where: { r.to(r[$0, Line.uses.owner]) == from }) {
                steps.refused = "\(ref): \(steps.pathLabel(next)) already has a link that ends at \(r.text(from)), and two links in a row cannot share a step"
                return
            }
            if overCap(ref, from, 0, in: next) {
                return
            }
        }
        Task {
            guard let b = await node.read() else {
                return
            }
            let s = sceneS
            func n(_ v: Double) -> Int { Int((v * Double(s)).rounded()) }
            let new = Link.Link(from: r.text(from), to: nextID, delta: Link.Sum(phi: n(at.phi), theta: n(at.theta), r: n(at.r), s: s))
            guard let to = putNode(frame.gridAt(frame.at(b.polar).add(frame.linkVec(new, Links.refTurn(b.ref))))) else {
                return
            }
            let made = r.addLink(from, to, home: steps.top, Package.Index(phi: new.delta.phi, theta: new.delta.theta, r: new.delta.r), s: s)
            named[new.name] = made
            startPair(made)
            link(made, after: l, in: next != 0 ? next : r.addStep(after: r[r.up(step), Line.steps.last]))
            steps.shape += 1
        }
    }
}

struct ChainTail: View {
    let model: Builder.Model
    let link: Int
    let ref: Package.LinkRef
    let step: Int
    @Environment(Builder.Cards.self) var cards

    var body: some View {
        if cards.tail == ref.name {
            draft
        } else {
            HStack(spacing: 10) {
                Text("＋ from \(ref.to)").font(.system(size: 16, weight: .semibold)).foregroundStyle(Card.blue)
                Text("a new node after \(ref.to)").font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            .contentShape(Rectangle())
            .onTapGesture { cards.tail = ref.name }
        }
    }

    var draft: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("\(ref.to) → \(model.nextID)").font(.system(size: 16, weight: .semibold))
                Text("new node, placed from \(ref.to)")
                    .font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            row("φ", Axis.phi, cards.newNode.at.phi)
            row("θ", Axis.theta, cards.newNode.at.theta)
            row("r", Axis.r, cards.newNode.at.r)
            HStack(spacing: 10) {
                Spacer(minLength: 0)
                Button("Cancel") { cards.tail = nil }.buttonStyle(CardPill(lit: false))
                Button("Add \(ref.to) → \(model.nextID)") {
                    model.chain(after: link, cards.newNode.at, from: step)
                    cards.tail = nil
                }.buttonStyle(CardPill(lit: true))
            }
            .cardCell()
        }
    }

    func row(_ label: String, _ k: String, _ v: Double) -> some View {
        HStack {
            Text(label).font(.system(size: 16))
            Spacer()
            StepperCell(value: Builder.num(v), down: { cards.newEdit(k, -1) }, up: { cards.newEdit(k, 1) },
                        typed: { cards.newEdit(k, 0, typed: $0) })
        }
        .cardCell()
    }
}
