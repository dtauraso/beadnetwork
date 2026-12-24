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

    func startPair(_ l: Link.Link) {
        guard let a = scene.places[l.from], let b = scene.places[l.to] else {
            return
        }
        let url = Package.linkFile(Package.dir(scene.path, holders[l.name] ?? steps.base), l.from, l.to)
        let was = scene.running.pairs.last { $0.0.name == l.name }?.1
        let (h, t) = Pairs.start(Pairs.Pair(frame: scene.seed.frame, link: l, a: a, b: b), at: url, after: was)
        scene.running.pairs.append((h, t))
        listen(h)
    }

    public func sendAmount(_ l: Link.Link, _ d: Axis.Ints) {
        pairs[l.name]?.send(.amount(d))
        requestRefresh()
    }

    func sendRef(_ id: String, _ m: Links.SetRef) {
        scene.places[id]?.send(.setRef(m))
    }

    func sendS(_ v: Int) {
        for h in pairs.values {
            h.send(.setS(v))
        }
        for id in nodes {
            scene.places[id]?.send(.setS(v))
        }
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
        for h in Array(pairs.values) {
            guard let r = await h.read() else {
                continue
            }
            ls.append(r.link)
            if !r.refused.isEmpty {
                refused = r.refused
            }
        }
        for l in ls where all[l.name] != nil && all[l.name]?.delta != l.delta {
            all[l.name]?.delta = l.delta
        }
        showLinks()
    }

    public var drawn: Pairs.Drawn {
        Pairs.drawn(nodes.compactMap { places[$0] }, links.filter { pairs[$0.name] != nil }, scene.seed.frame, scene.sceneCenter)
    }
}
