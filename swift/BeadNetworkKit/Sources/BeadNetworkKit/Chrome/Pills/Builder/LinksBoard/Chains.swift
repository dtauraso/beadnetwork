import SwiftUI

extension Builder.Model {
    public var nextID: String {
        String((nodes.compactMap { Int($0) }.max() ?? 0) + 1)
    }

    func chainLink(from l: Link.Link, to id: String, _ at: Link.Angles) -> Link.Link {
        let s = Link.shownS(self.s)
        func n(_ v: Double) -> Int { Int((v * Double(s)).rounded()) }
        return Link.Link(from: l.to, to: id, delta: Link.Sum(phi: n(at.phi), theta: n(at.theta), r: n(at.r), s: s))
    }

    public func chain(from l: Link.Link, _ at: Link.Angles, in step: [Int]) {
        guard let reload = steps.reload, let node = scene.places[l.to] else {
            return
        }
        let ref = Package.LinkRef(from: l.to, to: nextID)
        if overCap(ref, in: step) {
            return
        }
        if refuses(ref, after: [l.ref], in: step) {
            steps.refused = "\(ref.name): \(steps.pathLabel(step)) already has a link that ends at \(l.to), and two links in a row cannot share a step"
            return
        }
        Task {
            guard let b = await node.read() else {
                return
            }
            let new = chainLink(from: l, to: nextID, at)
            let c = frame.gridAt(frame.at(b.polar).add(frame.linkVec(new, Links.refTurn(b.ref))))
            guard putNode(new.to, c) else {
                return
            }
            link(new, after: l.ref, in: step)
            reload {}
        }
    }
}

struct ChainTail: View {
    let model: Builder.Model
    let link: Link.Link
    let path: [Int]
    @Environment(Builder.Cards.self) var cards

    var body: some View {
        if cards.tail == link.name {
            draft
        } else {
            HStack(spacing: 10) {
                Text("＋ from \(link.to)").font(.system(size: 16, weight: .semibold)).foregroundStyle(Card.blue)
                Text("a new node after \(link.to)").font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            .contentShape(Rectangle())
            .onTapGesture { cards.tail = link.name }
        }
    }

    var draft: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("\(link.to) → \(model.nextID)").font(.system(size: 16, weight: .semibold))
                Text("new node, placed from \(link.to)")
                    .font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            step("φ", Axis.phi, cards.newNode.at.phi)
            step("θ", Axis.theta, cards.newNode.at.theta)
            step("r", Axis.r, cards.newNode.at.r)
            HStack(spacing: 10) {
                Spacer(minLength: 0)
                Button("Cancel") { cards.tail = nil }.buttonStyle(CardPill(lit: false))
                Button("Add \(link.to) → \(model.nextID)") { model.chain(from: link, cards.newNode.at, in: model.steps.doc.step(path, by: 1)) }.buttonStyle(CardPill(lit: true))
            }
            .cardCell()
        }
    }

    func step(_ label: String, _ k: String, _ v: Double) -> some View {
        HStack {
            Text(label).font(.system(size: 16))
            Spacer()
            StepperCell(value: Builder.num(v), down: { cards.newEdit(k, -1) }, up: { cards.newEdit(k, 1) },
                        typed: { cards.newEdit(k, 0, typed: $0) })
        }
        .cardCell()
    }
}
