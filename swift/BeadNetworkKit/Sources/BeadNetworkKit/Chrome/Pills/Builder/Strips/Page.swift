import Foundation

extension Builder {
    struct Page {
        var items: [Int] = []
        var next = 0

        init(from: Int, _ n: Int, after: (Int) -> Int) {
            var at = from
            while at != 0 && items.count < n {
                items.append(at)
                at = after(at)
            }
            next = at
        }
    }
}

extension Builder.Model {
    func nodePage(from s: Int, _ n: Int) -> Builder.Page {
        let on = s != 0 && r.kind(s) == .node && r[s, Line.nodes.owner] == scene.top
        return Builder.Page(from: on ? s : r[scene.top, Line.nodes.first], n) { r[$0, Line.nodes.after] }
    }

    func linkPage(from s: Int, _ n: Int) -> Builder.Page {
        Builder.Page(from: exists(s) ? s : headLink, n, after: nextLink)
    }

    var headLink: Int {
        let l = firstHeld(steps.shown)
        return l != 0 ? l : firstTurned(r[steps.shown, Line.turns.first])
    }

    func nextLink(_ l: Int) -> Int {
        let home = r[l, Line.held.owner]
        if !steps.here(home) {
            return firstTurned(r[turn(l, in: steps.shown), Line.turns.after])
        }
        let a = r[l, Line.held.after]
        if a != 0 {
            return a
        }
        let up = home == steps.top ? 0 : firstHeld(r.up(home))
        return up != 0 ? up : firstTurned(r[steps.shown, Line.turns.first])
    }

    private func firstHeld(_ s: Int) -> Int {
        var at = s
        while at != 0 && r[at, Line.held.first] == 0 {
            at = at == steps.top ? 0 : r.up(at)
        }
        return at == 0 ? 0 : r[at, Line.held.first]
    }

    private func firstTurned(_ t: Int) -> Int {
        var t = t
        while t != 0 && steps.here(r[r[t, Line.uses.owner], Line.held.owner]) {
            t = r[t, Line.turns.after]
        }
        return t == 0 ? 0 : r[t, Line.uses.owner]
    }

    func typedLink(_ s: String) -> Int {
        let ends = s.split { "→->, ".contains($0) }.map { node(String($0)) }
        guard let a = ends.first, a != 0 else {
            return 0
        }
        let l = ends.count == 1 ? r[a, Line.out.first] : r.link(from: a, to: ends[1])
        return exists(l) ? l : 0
    }
}
