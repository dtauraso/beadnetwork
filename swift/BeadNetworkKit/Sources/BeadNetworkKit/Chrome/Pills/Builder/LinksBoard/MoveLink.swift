import SwiftUI

extension Builder.Model {
    func cannotMove(_ l: Int, to s: Int) -> String? {
        if s == r[l, Line.held.owner] {
            return "it is here"
        }
        if isFull(s) {
            return "\(steps.pathLabel(s)) holds \(Self.heldCap) links, and a step inside another holds no more"
        }
        let top = r.top(s)
        if top == steps.top {
            return nil
        }
        let ref = r.ref(l), a = r.node(ref.from, in: top), b = r.node(ref.to, in: top)
        if a == 0 || b == 0 {
            return "\(steps.pathLabel(top)) has no node \(a == 0 ? ref.from : ref.to)"
        }
        return r.link(from: a, to: b) != 0 ? "\(steps.pathLabel(top)) already has \(ref.name)" : nil
    }

    func moveLink(_ l: Int, to s: Int) {
        let ref = r.ref(l)
        if let why = cannotMove(l, to: s) {
            steps.refused = "\(ref.name) stays: \(why)"
            return
        }
        moving = 0
        r.append(l, .held, to: s)
        let top = r.top(s)
        if top == steps.top {
            steps.redraw(l)
            return
        }
        let was = r.all(l, .uses).map { r[$0, Line.turns.owner] }
        stopPair(l)
        r.each(l, .uses, r.dropTurn)
        r.each(l, .followers) { r.cut($0, .followers) }
        r.cut(l, .followers)
        r.join(l, from: r.node(ref.from, in: top), to: r.node(ref.to, in: top))
        for s in was.reversed() where s != 0 {
            dropEmpty(s)
        }
    }
}

struct MoveRow: View {
    let model: Builder.Model
    let link: Int

    var body: some View {
        HStack {
            Text(model.r.ref(link).name).font(.system(size: 16, weight: .semibold))
            Text("in " + model.steps.pathLabel(model.r[link, Line.held.owner]))
                .font(.system(size: 14)).foregroundStyle(Card.label2)
            Spacer()
            let on = model.moving == link
            if on && model.scene.top == Records.root {
                Button("To the scene") { model.moveLink(link, to: Records.root) }
                    .buttonStyle(CardPill(lit: false))
            }
            Button(on ? "Cancel" : "Move") { model.moving = on ? 0 : link }
                .buttonStyle(CardPill(lit: on))
        }
        .cardCell()
        if model.moving == link {
            Text("tap Move here on a step in the Steps card")
                .font(.system(size: 14)).foregroundStyle(Card.label2)
                .cardCell()
        }
    }
}
