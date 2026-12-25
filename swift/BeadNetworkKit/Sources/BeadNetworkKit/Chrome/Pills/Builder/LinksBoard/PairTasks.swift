import Foundation

extension Builder.Model {
    func liveNode(_ n: Int) -> Places.Handle? {
        let running = scene.running
        if let on = running.nodes[n] {
            return on.handle
        }
        if n == 0 || running.closed {
            return nil
        }
        let (h, t) = Places.start(r.place(n), frame: frame)
        running.nodes[n] = Startup.Live(handle: h, task: t, listener: Task {
            for await p in h.out where node(p.id) == n {
                r.setPlace(n, p)
                stage?.moved(p.id)
            }
        })
        return h
    }

    func livePair(_ l: Int) -> Pairs.Handle? {
        let running = scene.running
        if let on = running.pairs[l] {
            return on.handle
        }
        guard l != 0, let a = liveNode(r.from(l)), let b = liveNode(r.to(l)) else {
            return nil
        }
        let (h, t) = Pairs.start(Pairs.Pair(frame: frame, link: r.link(l), a: a, b: b))
        running.pairs[l] = Startup.Live(handle: h, task: t, listener: Task {
            for await c in h.out where !Task.isCancelled {
                r.setDelta(l, c.delta)
                stage?.turned(l)
                if !c.refused.isEmpty {
                    steps.refused = c.refused
                }
            }
        })
        return h
    }

    func stopPair(_ l: Int) {
        if let on = scene.running.pairs.removeValue(forKey: l) {
            on.listener.cancel()
            on.handle.stop()
        }
        openLinks.remove(l)
        if moving == l {
            moving = 0
        }
        stage?.dropped(l)
    }

    func sendAmount(_ l: Int, _ d: Axis.Ints) { livePair(l)?.send(.amount(d)) }

    func sendRef(_ id: String, _ m: Links.SetRef) { liveNode(node(id))?.send(.setRef(m)) }

    func drawnNode(_ id: String) -> Pairs.DrawnNode? {
        let n = node(id)
        return n == 0 ? nil : Pairs.drawn(r.place(n), frame, scene.sceneCenter)
    }

    func drawnArrow(_ l: Int) -> Pairs.Arrow {
        Pairs.drawn(r.link(l), r.place(r.from(l)), frame, scene.sceneCenter)
    }
}
