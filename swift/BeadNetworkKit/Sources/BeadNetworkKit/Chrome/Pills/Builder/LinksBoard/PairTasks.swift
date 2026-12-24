import Foundation

extension Builder.Model {
    func listen(_ h: Pairs.Handle) {
        pairs[h.name] = h
        Task {
            for await c in h.out {
                if all[c.name] != nil && all[c.name]?.delta != c.delta {
                    all[c.name]?.delta = c.delta
                }
                stage?.turned(c.name)
                if !c.refused.isEmpty {
                    steps.refused = c.refused
                }
            }
        }
    }

    func listen(_ h: Places.Handle) {
        Task {
            for await p in h.out {
                places[p.id] = p
                stage?.moved(p.id)
            }
        }
    }

    func startPair(_ l: Link.Link) {
        guard let a = scene.places[l.from], let b = scene.places[l.to] else {
            return
        }
        let url = Package.linkFile(Package.dir(scene.path, steps.holders[l.name] ?? steps.base), l.from, l.to)
        let was = scene.running.pairs.last { $0.0.name == l.name }?.1
        let (h, t) = Pairs.start(Pairs.Pair(frame: scene.seed.frame, link: l, a: a, b: b), at: url, after: was)
        scene.running.pairs.append((h, t))
        listen(h)
    }

    public func sendAmount(_ l: Link.Link, _ d: Axis.Ints) {
        pairs[l.name]?.send(.amount(d))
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
    }

    var drawn: Pairs.Drawn {
        Pairs.drawn(nodes.compactMap { places[$0] }, shownLinks.compactMap { all[$0] }, scene.seed.frame, scene.sceneCenter)
    }

    func drawnNode(_ id: String) -> Pairs.DrawnNode? {
        places[id].map { Pairs.drawn($0, scene.seed.frame, scene.sceneCenter) }
    }

    func drawnArrow(_ name: String) -> Pairs.Arrow? {
        all[name].flatMap { l in places[l.from].map { Pairs.drawn(l, $0, scene.seed.frame, scene.sceneCenter) } }
    }
}
