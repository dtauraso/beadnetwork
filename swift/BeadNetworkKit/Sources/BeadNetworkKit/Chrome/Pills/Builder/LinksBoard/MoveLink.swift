import SwiftUI

extension Builder.Model {
    func cannotMove(_ l: Int, to top: Int) -> String? {
        if top == steps.top {
            return "it is here"
        }
        let ref = r.ref(l), a = r.node(ref.from, in: top), b = r.node(ref.to, in: top)
        if a == 0 || b == 0 {
            return "\(steps.pathLabel(top)) has no node \(a == 0 ? ref.from : ref.to)"
        }
        return r.link(from: a, to: b) != 0 ? "\(steps.pathLabel(top)) already has \(ref.name)" : nil
    }

    func moveLink(_ l: Int, to top: Int) {
        let ref = r.ref(l)
        if let why = cannotMove(l, to: top) {
            steps.refused = "\(ref.name) stays: \(why)"
            return
        }
        moving = 0
        steps.refused = ""
        r.append(l, .held, to: top)
        let was = r.all(l, .uses).map { r[$0, Line.turns.owner] }
        closePair(l)
        r.each(l, .uses, r.dropTurn)
        r.each(l, .followers) { r.cut($0, .followers) }
        r.cut(l, .followers)
        r.join(l, from: r.node(ref.from, in: top), to: r.node(ref.to, in: top))
        for s in was.reversed() where s != 0 {
            dropEmpty(s)
        }
    }
}
