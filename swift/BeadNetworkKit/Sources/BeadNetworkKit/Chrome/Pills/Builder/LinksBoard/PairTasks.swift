import Foundation

extension Builder.Model {
    func listen(_ n: Int, _ h: Places.Handle) {
        scene.running.listening.append(Task {
            for await p in h.out where at[p.id] == n {
                if p != shownPlace(n) {
                    r.setPlace(n, p)
                }
                stage?.moved(p.id)
            }
        })
    }

    func startPair(_ l: Int) {
        guard let a = scene.places[r.from(l)], let b = scene.places[r.to(l)] else {
            return
        }
        let (h, t) = Pairs.start(Pairs.Pair(frame: scene.frame, link: shownLink(l), a: a, b: b))
        let listener = Task {
            for await c in h.out where !Task.isCancelled {
                if c.delta != shownLink(l).delta {
                    r.setDelta(l, c.delta)
                }
                stage?.turned(c.name)
                if !c.refused.isEmpty {
                    steps.refused = c.refused
                }
            }
        }
        scene.running.pairs.append((h, t))
        scene.running.listening.append(listener)
        pairs[l] = LivePair(handle: h, listener: listener)
    }

    func stopPair(_ l: Int) {
        pairs[l]?.listener.cancel()
        pairs[l]?.handle.stop()
        pairs[l] = nil
        let name = r.ref(l).name
        named[name] = nil
        openLinks.remove(name)
        if moving == l {
            moving = 0
        }
        steps.redraw(l)
    }

    func sendAmount(_ l: Int, _ d: Axis.Ints) { pairs[l]?.handle.send(.amount(d)) }

    func sendRef(_ id: String, _ m: Links.SetRef) {
        at[id].flatMap { scene.places[$0] }?.send(.setRef(m))
    }

    func sendS(_ v: Int) {
        for p in pairs.values {
            p.handle.send(.setS(v))
        }
        for h in scene.places.values {
            h.send(.setS(v))
        }
    }

    func drawnNode(_ id: String) -> Pairs.DrawnNode? {
        at[id].map { Pairs.drawn(shownPlace($0), frame, scene.sceneCenter) }
    }

    func drawnArrow(_ name: String) -> Pairs.Arrow? {
        named[name].map { l in
            Pairs.drawn(shownLink(l), shownPlace(r.from(l)), frame, scene.sceneCenter)
        }
    }

    func shownLink(_ l: Int) -> Link.Link { Link.normalized(r.link(l), sceneS) }

    private func shownPlace(_ n: Int) -> Places.Place {
        var p = r.place(n)
        p.ref.rescale(sceneS)
        return p
    }
}
