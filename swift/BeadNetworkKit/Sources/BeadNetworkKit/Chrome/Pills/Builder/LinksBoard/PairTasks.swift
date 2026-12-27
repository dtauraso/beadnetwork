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

    func closePair(_ l: Int) {
        openLinks.remove(l)
        if moving == l {
            moving = 0
        }
        stage?.dropped(l)
    }

    func sendRef(_ id: String, _ m: Links.SetRef) { liveNode(node(id))?.send(.setRef(m)) }

    func drawnNode(_ id: String) -> Pairs.DrawnNode? {
        let n = node(id)
        return n == 0 ? nil : Pairs.drawn(r.place(n), frame, scene.sceneCenter)
    }

    func drawnArrow(_ l: Int) -> Pairs.Arrow {
        Pairs.drawn(r.link(l), r.place(r.from(l)), frame, scene.sceneCenter)
    }
}
