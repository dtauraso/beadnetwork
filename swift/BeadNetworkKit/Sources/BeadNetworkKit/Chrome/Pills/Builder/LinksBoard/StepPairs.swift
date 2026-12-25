import Foundation

extension Builder.Model {
    var links: [Int] {
        let r = steps.r, shown = steps.shown
        var out: [Int] = [], at = shown
        while at != 0 {
            out += r.all(at, .held)
            at = at == steps.top ? 0 : r.up(at)
        }
        r.each(shown, .turns) { t in
            let l = r[t, Line.uses.owner]
            if !steps.here(r[l, Line.held.owner]) {
                out.append(l)
            }
        }
        return out.map { ($0, r.ref($0)) }.sorted {
            $0.1.from != $1.1.from ? Pairs.byBytes($0.1.from, $1.1.from) : Pairs.byBytes($0.1.to, $1.1.to)
        }.map(\.0)
    }

    var shownLinks: Set<String> { Set(links.map { steps.r.ref($0).name }) }

    func shows(_ name: String) -> Bool {
        guard let l = named[name] else { return false }
        return steps.here(steps.r[l, Line.held.owner]) || turn(l, in: steps.shown) != 0
    }

    func turn(_ l: Int, in step: Int) -> Int {
        let r = steps.r
        return r.turn(of: l) { r[$0, Line.turns.owner] == step }
    }

    func leads(_ a: Int, to l: Int) -> Bool {
        var at = l
        while at != 0 && at != a {
            at = steps.r[at, Line.followers.owner]
        }
        return at != 0
    }

    static let nodeCap = 10

    func overCap(_ name: String, _ a: Int, _ b: Int, in step: Int) -> Bool {
        let r = steps.r
        var on: Set<Int> = [a, b]
        if step != 0 {
            r.each(step, .turns) { on.formUnion([r.from(r[$0, Line.uses.owner]), r.to(r[$0, Line.uses.owner])]) }
        }
        if on.count > Self.nodeCap {
            steps.refused = "\(name): \(steps.pathLabel(step)) would have \(on.count) nodes, and a step holds at most \(Self.nodeCap)"
            return true
        }
        return false
    }

    func refuses(_ a: Int, _ b: Int, after up: Int, in step: Int) -> Bool {
        let r = steps.r
        var t = step == 0 ? 0 : r[step, Line.turns.first]
        while t != 0 {
            let l = r[t, Line.uses.owner]
            if r.to(l) == a || r.from(l) == b || up == 0 && comesBack(a, b, l) {
                return true
            }
            t = r[t, Line.turns.after]
        }
        return comesBack(a, b, up)
    }

    private func comesBack(_ a: Int, _ b: Int, _ up: Int) -> Bool {
        let r = steps.r
        var at = up
        while at != 0 {
            if r.from(at) == b && r.to(at) == a {
                return true
            }
            at = r[at, Line.followers.owner]
        }
        return false
    }

    private func beside(_ l: Int, _ step: Int) -> Int {
        let r = steps.r, up = r.up(step)
        var best = 0, first = Int.max
        r.each(l, .uses) { t in
            let s = r[t, Line.turns.owner]
            if s != 0 && r.up(s) == up && r.number(s) < first {
                best = t
                first = r.number(s)
            }
        }
        return best
    }

    func link(_ l: Int, after up: Int, in step: Int) {
        let r = steps.r
        if turn(l, in: step) == 0 {
            let old = r.turn(of: l) { r[$0, Line.loose.owner] == step }, t = beside(l, step)
            if t != 0 {
                let was = r[t, Line.turns.owner]
                if old != 0 {
                    r.dropTurn(old)
                }
                r.moveTurn(t, to: step)
                dropEmpty(was)
            } else if old != 0 {
                r.moveTurn(old, to: step)
            } else {
                _ = r.addTurn(step, l)
            }
        }
        r.cut(l, .followers)
        if up != 0 && !leads(l, to: up) {
            r.append(l, .followers, to: up)
        }
        let next = steps.next(step)
        if next != 0 {
            r.each(next, .turns) { t in
                let f = r[t, Line.uses.owner]
                if r.from(f) == r.to(l) && r.to(f) != r.from(l) && r[f, Line.followers.owner] == 0 && !leads(f, to: l) {
                    r.append(f, .followers, to: l)
                }
            }
        }
    }
}
