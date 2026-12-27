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

    func play() {
        if refuses(1) {
            return
        }
        for t in turns {
            let l = r[t, Line.uses.owner]
            r.setDelta(l, next(t).delta)
            move(r.to(l), tip(l))
        }
        finish(played + 1)
    }

    func reset() {
        if refuses(-played) {
            return
        }
        var into: [Int: Int] = [:]
        for _ in 0..<played {
            for t in turns.reversed() {
                let l = r[t, Line.uses.owner], a = r.from(l), b = r.to(l)
                if into[b] == nil {
                    move(a, point(b).sub(tip(l).sub(point(a))))
                    into[a] = nil
                }
                r.setDelta(l, next(t, times: -1).delta)
                into[b] = l
            }
        }
        for t in turns {
            let l = r[t, Line.uses.owner]
            if into[r.to(l)] != nil {
                into[r.to(l)] = l
            }
        }
        while let (b, l) = into.first(where: { into[r.from($0.value)] == nil }) {
            move(b, tip(l))
            into[b] = nil
        }
        finish(0)
    }

    private func refuses(_ n: Int) -> Bool {
        let bad = turns.first { next($0, times: n).delta.r < 0 }
        steps.refused = bad.map { "\(next($0).name): its r would go below 0, so nothing moves" } ?? ""
        return bad != nil
    }

    private func point(_ n: Int) -> Link.Vec3 { frame.at(r.place(n).polar) }

    private func tip(_ l: Int) -> Link.Vec3 { Pairs.end(frame, r.link(l), r.place(r.from(l))) }

    private func move(_ n: Int, _ at: Link.Vec3) {
        var p = r.place(n)
        p.polar = frame.gridNear(at, p.polar)
        r.setPlace(n, p)
        scene.running.nodes[n]?.handle.send(.toward(at))
    }

    private func finish(_ count: Int) {
        r[steps.top, Field.Step.played] = count
        stage?.redraw()
    }

    func turn(of l: Int) -> Int {
        let open = turn(l, in: steps.shown)
        return open != 0 ? open : r.all(l, .uses).first { r[$0, Line.turns.owner] != 0 } ?? 0
    }

    func nextArrow(_ l: Int) -> Pairs.Arrow? {
        let t = turn(of: l)
        if t == 0 || r.amount(t).d.isZero || next(t).delta.r < 0 {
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
