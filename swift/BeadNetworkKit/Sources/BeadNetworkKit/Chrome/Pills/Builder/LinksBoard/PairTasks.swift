import Foundation

extension Builder.Model {
    func listen(_ h: Pairs.Handle) {
        pairs[h.name] = h
    }

    func listen(_ h: Places.Handle) {
        Task {
            for await p in h.out {
                places[p.id] = p
                polars[p.id] = p.polar
                refs[p.id] = p.ref
            }
        }
    }

    func refEdits(_ id: String) -> Package.Edits {
        pairs.values.filter { $0.from == id }.map(\.name).sorted().first.flatMap { pairEdits[$0] } ?? scene.edits
    }

    public func sendAmount(_ l: Link.Link, _ d: Axis.Ints) {
        pairs[l.name]?.send(.amount(d))
        requestRefresh()
    }

    func sendRef(_ id: String, _ m: Links.SetRef) {
        scene.places[id]?.send(.setRef(m, refEdits(id)))
    }

    func sendS(_ v: Int) {
        for h in pairs.values {
            h.send(.setS(v))
        }
        for id in nodes {
            scene.places[id]?.send(.setS(v, refEdits(id)))
        }
        requestRefresh()
    }

    func startPair(_ from: String, _ to: String) {
        if from == to || pairs[from + "→" + to] != nil {
            return
        }
        if let why = scene.live.doc.held(from, to, near: steps.base) {
            refused = why
            return
        }
        guard let a = scene.places[from], let b = scene.places[to] else {
            refused = "\(from)→\(to): one of the two has no node task, so the pair is not made"
            return
        }
        var l = Link.Link(from: from, to: to)
        l.setS(Link.shownS(self.s))
        let (h, t) = Pairs.start(Pairs.Pair(frame: scene.seed.frame, link: l, a: a, b: b), edits: scene.edits)
        scene.running.tasks.append(t)
        holders[l.name] = steps.base
        pairEdits[l.name] = scene.edits
        listen(h)
        scene.edits.send(.pair(l))
        requestRefresh()
    }

    func stopPair(_ from: String, _ to: String) {
        let name = from + "→" + to
        guard pairs[name] != nil else {
            return
        }
        let edits = pairEdits[name] ?? scene.edits
        quietStop(name)
        edits.send(.unpair(from: from, to: to))
        requestRefresh()
    }

    public func requestRefresh() {
        if refreshing {
            refreshAgain = true
            return
        }
        refreshing = true
        Task {
            repeat {
                refreshAgain = false
                await refresh()
            } while refreshAgain
            refreshing = false
        }
    }

    public func refresh() async {
        var ls: [Link.Link] = []
        for h in pairs.values {
            guard let r = await h.read() else {
                continue
            }
            ls.append(r.link)
            if !r.refused.isEmpty {
                refused = r.refused
            }
        }
        links = Pairs.sortLinks(ls)
    }

    public var drawn: Pairs.Drawn {
        Pairs.drawn(nodes.compactMap { places[$0] }, links.filter { pairs[$0.name] != nil }, scene.seed.frame, scene.sceneCenter)
    }
}
