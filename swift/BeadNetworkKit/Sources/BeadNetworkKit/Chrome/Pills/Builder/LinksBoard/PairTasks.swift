import Foundation

extension Builder.Model {
    func listen(_ h: Pairs.Handle) {
        pairs[h.name] = h
        starting[h.from, default: [:]][h.name] = h
        ending[h.to, default: [:]][h.name] = h
        for u in (ending[h.from] ?? [:]).values {
            u.send(.copyTo(h))
        }
        for d in (starting[h.to] ?? [:]).values {
            h.send(.copyTo(d))
        }
        Task {
            for await p in h.out where pairs[h.name] != nil {
                parts[h.name] = p
            }
        }
    }

    public func sendAmount(_ l: Link.Link, _ d: Axis.Ints) {
        pairs[l.name]?.send(.amount(d))
        Task { await refresh() }
    }

    func sendRef(_ id: String, _ m: Links.SetRef) {
        let out = pairs.values.filter { $0.from == id }
        for h in out {
            h.send(.setRef(m))
        }
        if out.isEmpty {
            var r = ref(id)
            r.set(m)
            refs[id] = r
            scene.edits.send(.ref(id, r))
        }
        Task { await refresh() }
    }

    func sendS(_ v: Int) {
        for h in pairs.values {
            h.send(.setS(v))
        }
        for id in nodes where !pairs.values.contains(where: { $0.from == id }) {
            var r = ref(id)
            r.rescale(v)
            refs[id] = r
            scene.edits.send(.ref(id, r))
        }
        Task { await refresh() }
    }

    func startPair(_ from: String, _ to: String) {
        if from == to || pairs[from + "→" + to] != nil {
            return
        }
        guard let ap = polars[from], let bp = polars[to] else {
            refused = "\(from)→\(to): one of the two has no polar, so the pair is not made"
            return
        }
        let s = Link.shownS(self.s)
        var r = ref(from)
        r.rescale(s)
        var l = Link.Link(from: from, to: to)
        l.setS(s)
        let p = Pairs.Pair(frame: scene.seed.frame, link: l, a: Pairs.A(id: from, polar: ap, ref: r), b: Pairs.B(id: to, polar: bp))
        let (h, t) = Pairs.start(p, edits: scene.edits, sceneCenter: scene.sceneCenter)
        scene.running.tasks.append(t)
        holders[l.name] = steps.base
        pairEdits[l.name] = scene.edits
        listen(h)
        scene.edits.send(.pair(l))
    }

    func stopPair(_ from: String, _ to: String) {
        let name = from + "→" + to
        guard pairs[name] != nil else {
            return
        }
        let edits = pairEdits[name] ?? scene.edits
        quietStop(name)
        edits.send(.unpair(from: from, to: to))
    }

    public func refresh() async {
        var ls: [Link.Link] = []
        var asB: [String: Links.PolarCounts] = [:]
        for h in pairs.values {
            guard let r = await h.read() else {
                continue
            }
            ls.append(r.pair.link)
            polars[r.pair.a.id] = r.pair.a.polar
            refs[r.pair.a.id] = r.pair.a.ref
            asB[r.pair.b.id] = r.pair.b.polar
            if !r.refused.isEmpty {
                refused = r.refused
            }
        }
        polars.merge(asB) { $1 }
        links = Pairs.sortLinks(ls)
    }

    public var drawn: Pairs.Drawn {
        let lone = nodes.compactMap { id in
            polars[id].map { Pairs.drawn(Pairs.A(id: id, polar: $0, ref: ref(id)), scene.seed.frame, scene.sceneCenter) }
        }
        return Pairs.drawn(Array(parts.values), lone: lone, sceneCenter: scene.sceneCenter)
    }
}
