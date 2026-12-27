import Foundation

extension Builder.Model {
    var played: Int { r[steps.top, Field.Step.played] }

    var turns: [Int] {
        var out: [Int] = []
        var s = steps.leaf(in: steps.top)
        while s != 0 {
            out += r.all(s, .turns)
            s = steps.leaf(after: s, under: steps.top)
        }
        return out
    }

    func next(_ t: Int, times n: Int = 1) -> Link.Link {
        let d = r.amount(t).d
        var l = r.link(r[t, Line.uses.owner])
        l.delta = l.delta.add(Axis.Ints(phi: d.phi * n, theta: d.theta * n, r: d.r * n))
        return l
    }

    func play() { visit(turns, times: 1, played: played + 1) }

    func reset() { visit(turns.reversed(), times: -played, played: 0) }

    private func visit(_ order: [Int], times n: Int, played: Int) {
        if let bad = order.first(where: { next($0, times: n).delta.r < 0 }) {
            steps.refused = "\(next(bad).name): its r would go below 0, so nothing moves"
            return
        }
        steps.refused = ""
        for t in order {
            r.setDelta(r[t, Line.uses.owner], next(t, times: n).delta)
            r[t, Field.Turn.applied] = n > 0 ? 1 : 0
        }
        for t in turns {
            placeEnd(r[t, Line.uses.owner])
        }
        r[steps.top, Field.Step.played] = played
        stage?.redraw()
    }

    private func placeEnd(_ l: Int) {
        let b = r.to(l), at = Pairs.end(frame, r.link(l), r.place(r.from(l)))
        var p = r.place(b)
        p.polar = frame.gridNear(at, p.polar)
        r.setPlace(b, p)
        scene.running.nodes[b]?.handle.send(.toward(at))
    }

    func turn(of l: Int) -> Int {
        let open = turn(l, in: steps.shown)
        return open != 0 ? open : r.all(l, .uses).first { r[$0, Line.turns.owner] != 0 } ?? 0
    }

    func nextArrow(_ l: Int) -> Pairs.Arrow? {
        let t = turn(of: l)
        if t == 0 || r[t, Field.Turn.applied] == 1 || r.amount(t).d.isZero || next(t).delta.r < 0 {
            return nil
        }
        return Pairs.drawn(next(t), r.place(r.from(l)), frame, scene.sceneCenter)
    }

    func colour(_ l: Int) -> Int? {
        let t = turn(of: l)
        return t == 0 ? nil : Builder.stepColourAt(r.number(r[t, Line.turns.owner]))
    }

    func colour(ofNode id: String) -> Int? {
        let out = r.all(node(id), .out)
        return colour(out.first { turn($0, in: steps.shown) != 0 } ?? out.first { colour($0) != nil } ?? 0)
    }
}
