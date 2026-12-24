import SwiftUI
import RealityKit

extension NetworkView {
    func orbit(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { g in
                if panning {
                    return
                }
                let view = Orbit.View(width: size.width, height: size.height)
                if held == nil && !orbiting {
                    held = Scenes.scene(for: network.path).nodesDraggable
                        ? NodeGrab.grab(entities.viewpoint, view, g.startLocation.x, g.startLocation.y, entities.latest.nodes)
                        : nil
                    orbiting = held == nil
                }
                if let h = held {
                    if let t = h.target(entities.viewpoint, view, g.location.x, g.location.y), let inbox = network.geomInboxes[h.node] {
                        NodeRun.send(inbox, .drag(target: t), "NetworkView.drag")
                    }
                    return
                }
                if press == nil {
                    let from = resume ? g.location : g.startLocation
                    resume = false
                    press = Orbit.Press(entities.viewpoint, view, sphere, entities.centers, from.x, from.y, onGrip: onGrip(view, from))
                }
                if let v = press?.apply(g.location.x, g.location.y) {
                    entities.viewpoint = v
                }
            }
            .onEnded { _ in
                resume = false
                if held != nil {
                    held = nil
                    return
                }
                orbiting = false
                press = nil
                Camera.persistViewpoint(network.path, entities.viewpoint)
            }
    }

    #if canImport(UIKit)
    func pan(_ size: CGSize) -> TwoFingerPan {
        TwoFingerPan(
            began: {
                if let p = press {
                    entities.viewpoint = p.camera
                }
                press = nil
                held = nil
                orbiting = true
                panning = true
            },
            changed: { dx, dy in
                entities.viewpoint = Orbit.pan(entities.viewpoint, Orbit.View(width: size.width, height: size.height), dx, dy)
            },
            ended: {
                panning = false
                resume = true
                Camera.persistViewpoint(network.path, entities.viewpoint)
            }
        )
    }
    #endif

    func home() {
        guard let v = FitButton.home(entities.latest.nodes.values.map { ($0.center, $0.radius) }, size: entities.size) else {
            return
        }
        entities.viewpoint = v
        Camera.persistViewpoint(network.path, v)
    }

    func deleteSelected() {
        guard !selected.isEmpty, let reload else {
            return
        }
        let path = network.path, id = selected
        if let why = Dispatch.refuseStructural(path, kind: nil) {
            refused = why
            return
        }
        reload { try RingFiles.removeNode(path, id) }
    }

    func onGrip(_ view: Orbit.View, _ p: CGPoint) -> Bool {
        guard let sphere, entities.flags["overlays"], entities.flags["handholds"] else {
            return false
        }
        let grips = GuideEntities.gripPoints(sphere)
        return Orbit.hitsAny(entities.viewpoint, view, p.x, p.y, grips.points, radius: grips.radius)
    }

    func select(_ size: CGSize) -> some Gesture {
        SpatialTapGesture()
            .onEnded { e in
                let view = Orbit.View(width: size.width, height: size.height)
                let under = NodeGrab.hit(entities.viewpoint, view, e.location.x, e.location.y, NodeGrab.targets(entities.latest.nodes))
                refused = nil
                if let kind = placing {
                    placing = nil
                    place(kind, view, e.location, under: under?.center)
                    return
                }
                selected = under?.id ?? ""
                entities.selected = selected
            }
    }

    func place(_ kind: String, _ view: Orbit.View, _ p: CGPoint, under: Vectors.Vec3?) {
        guard let reload else {
            return
        }
        let v = entities.viewpoint
        let center = sphere?.center ?? .zero
        let anchor = under ?? entities.latest.nodes[selected]?.center ?? center
        let normal = v.pivot.sub(Camera.eyeOf(v)).normalize()
        let drop = NodeGrab.planePoint(v, view, p.x, p.y, anchor, normal) ?? .zero
        do {
            reload(try Dispatch.createNode(network.path, kind: kind, drop: drop, nodes: entities.latest.nodes, center: center))
        } catch {
            refused = "\(error)"
        }
    }

    var palette: [String] {
        let s = Scenes.scene(for: network.path)
        guard s.editable, s.nodePalette || s.plusButton, reload != nil else {
            return []
        }
        return s.kinds
    }

    func fingers(_ size: CGSize) -> some Gesture {
        Orbit.TwoTouch.fingers { c in
            let view = Orbit.View(width: size.width, height: size.height)
            guard let c else {
                if two != nil {
                    two = nil
                    panning = false
                    resume = true
                    Camera.persistViewpoint(network.path, entities.viewpoint)
                }
                return
            }
            if two == nil {
                let node = NodeGrab.hit(entities.viewpoint, view, c.x, c.y, NodeGrab.targets(entities.latest.nodes))
                two = Orbit.TwoTouch(Orbit.Pinch(press?.camera ?? entities.viewpoint, entities.centers, toward: node?.center), at: c)
                press = nil
                held = nil
                orbiting = true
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
