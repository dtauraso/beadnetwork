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
        turnAll(1)
        move(turns.map { t in
            let l = r[t, Line.uses.owner]
            return (r.to(l), tip(l))
        })
        finish(played + 1)
    }

    func reset() {
        if refuses(-played) {
            return
        }
        var into: [Int: Int] = [:]
        for t in turns {
            let l = r[t, Line.uses.owner]
            into[r.to(l)] = l
        }
        var back = Set(into.keys)
        for _ in 0..<played {
            let starts = into.values.filter { back.contains(r.to($0)) && into[r.from($0)] != nil }.map { l in
                (r.from(l), point(r.to(l)).sub(tip(l).sub(point(r.from(l)))))
            }
            move(starts)
            back = Set(starts.map { $0.0 })
            turnAll(-1)
        }
        while let l = into.values.first(where: { !back.contains(r.to($0)) && (back.contains(r.from($0)) || into[r.from($0)] == nil) }) {
            move([(r.to(l), tip(l))])
            back.insert(r.to(l))
        }
        finish(0)
    }

    private func refuses(_ n: Int) -> Bool {
        let bad = turns.first { next($0, times: n).delta.r < 0 }
        steps.refused = bad.map { "\(next($0).name): its r would go below 0, so nothing moves" } ?? ""
        return bad != nil
    }

    private func turnAll(_ n: Int) {
        for t in n < 0 ? turns.reversed() : turns {
            r.setDelta(r[t, Line.uses.owner], next(t, times: n).delta)
        }
    }

    private func point(_ n: Int) -> Link.Vec3 { frame.at(r.place(n).polar) }

    private func tip(_ l: Int) -> Link.Vec3 { Pairs.end(frame, r.link(l), r.place(r.from(l))) }

    private func move(_ to: [(Int, Link.Vec3)]) {
        for (n, at) in to {
            var p = r.place(n)
            p.polar = frame.gridNear(at, p.polar)
            r.setPlace(n, p)
            scene.running.nodes[n]?.handle.send(.toward(at))
        }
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
