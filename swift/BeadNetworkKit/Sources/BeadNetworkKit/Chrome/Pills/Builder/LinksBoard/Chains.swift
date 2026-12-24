import SwiftUI

extension Builder.Model {
    public var nextID: String {
        String((nodes.compactMap { Int($0) }.max() ?? 0) + 1)
    }

    func chainLink(from l: Link.Link, to id: String) -> Link.Link {
        let s = Link.shownS(self.s)
        let at = newNode.at
        func n(_ v: Double) -> Int { Int((v * Double(s)).rounded()) }
        return Link.Link(from: l.to, to: id, delta: Link.Sum(phi: n(at.phi), theta: n(at.theta), r: n(at.r), s: s))
    }

    public func chain(from l: Link.Link, in step: [Int]) {
        guard let reload, let bp = polars[l.to] else {
            return
        }
        let link = chainLink(from: l, to: nextID)
        let c = frame.gridAt(frame.at(bp).add(frame.linkVec(link, Links.refTurn(ref(l.to)))))
        if let why = Dispatch.addChainNode(scene.live, top: scene.top, at: c, link: link, after: l, in: step) {
            refused = why
            return
        }
        tail = nil
        reload()
    }
}

struct ChainTail: View {
    let model: Builder.Model
    let link: Link.Link
    let path: [Int]

    var body: some View {
        if model.tail == link.name {
            draft
        } else {
            HStack(spacing: 10) {
                Text("＋ from \(link.to)").font(.system(size: 16, weight: .semibold)).foregroundStyle(Card.blue)
                Text("a new node after \(link.to)").font(.system(size: 14)).foregroundStyle(Card.label2)
                Spacer(minLength: 0)
            }
            .cardCell()
            .contentShape(Rectangle())
            .onTapGesture { model.tail = link.name }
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
            step("φ", Axis.phi, model.newNode.at.phi)
            step("θ", Axis.theta, model.newNode.at.theta)
            step("r", Axis.r, model.newNode.at.r)
            HStack(spacing: 10) {
                Spacer(minLength: 0)
                Button("Cancel") { model.tail = nil }.buttonStyle(CardPill(lit: false))
                Button("Add \(link.to) → \(model.nextID)") { model.chain(from: link, in: model.doc.step(path, by: 1)) }.buttonStyle(CardPill(lit: true))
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
