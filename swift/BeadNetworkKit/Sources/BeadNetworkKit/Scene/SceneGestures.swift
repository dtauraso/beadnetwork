import SwiftUI

extension SceneView {
    func fingers(_ size: CGSize) -> some Gesture {
        Orbit.TwoTouch.fingers { c in
            let view = Orbit.View(width: size.width, height: size.height)
            guard let c else {
                if two != nil {
                    two = nil
                    panning = false
                    resume = true
                    Camera.persistViewpoint(scene.path, entities.viewpoint)
                }
                return
            }
            if two == nil {
                let targets = (entities.drawn?.nodes ?? []).map { NodeGrab.Target(id: $0.id, center: $0.center, radius: Double(SceneEntities.nodeRadius)) }
                let node = NodeGrab.hit(entities.viewpoint, view, c.x, c.y, targets)
                two = Orbit.TwoTouch(Orbit.Pinch(press?.camera ?? entities.viewpoint, centers, toward: node?.center), at: c)
                press = nil
                panning = true
            }
            two?.now = c
            if let t = two {
                entities.viewpoint = t.viewpoint(view)
            }
        }
    }

    func zoom(_ size: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { g in
                two?.magnification = g.magnification
                if let t = two {
                    entities.viewpoint = t.viewpoint(Orbit.View(width: size.width, height: size.height))
                }
            }
    }
}
