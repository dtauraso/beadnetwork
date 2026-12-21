import Foundation

extension Builder.Model {
    var linkHolders: [[Int]] {
        let p = openPath
        let b = steps.base.count
        return [steps.base] + (b < p.count ? (b + 1...p.count).map { Array(p.prefix($0)) } : [])
    }

    func inEffect() -> [String: (link: Link.Link, at: [Int])] {
        var out: [String: (link: Link.Link, at: [Int])] = [:]
        for at in linkHolders {
            for (to, n) in doc.nodes(at: at) {
                for (from, f) in n.links {
                    let l = Link.Link(from: from, to: to, delta: Link.Sum(phi: f.phi, theta: f.theta, r: f.r, s: f.s), chainedFrom: f.chainedFrom, place: f.place)
                    out[l.name] = (l, at)
                }
            }
        }
        return out
    }

    func quietStop(_ name: String) {
        let h = pairs[name]
        pairs[name] = nil
        holders[name] = nil
        pairEdits[name] = nil
        h?.stop()
    }

    func syncPairs() {
        guard listening else {
            return
        }
        let want = inEffect()
        let on = linkHolders
        for name in Array(pairs.keys) {
            let at = holders[name] ?? steps.base
            if !on.contains(at) || (want[name].map { $0.at != at } ?? false) {
                quietStop(name)
            }
        }
        for (name, w) in want where pairs[name] == nil {
            runPair(w.link, at: w.at)
        }
        Task { await refresh() }
    }

    func runPair(_ l: Link.Link, at: [Int]) {
        guard let a = scene.places[l.from], let b = scene.places[l.to] else {
            return
        }
        let edits = scene.live.begin(top: scene.top, at: at)
        let p = Pairs.Pair(frame: scene.seed.frame, link: Link.normalized(l, Link.shownS(self.s)), a: a, b: b)
        let (h, t) = Pairs.start(p, edits: edits)
        scene.running.tasks.append(t)
        holders[l.name] = at
        pairEdits[l.name] = edits
        listen(h)
    }
}
