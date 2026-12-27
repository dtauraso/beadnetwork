import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var model: Builder.Model?
    var nodeAt: [String: Int] = [:]
    var slots = 0
    var freeSlots: [Int] = []
    var arrowAt: [Int: Int] = [:]
    var arrows = 0
    var freeArrows: [Int] = []
    var viewpoint: Camera.Viewpoint {
        didSet { placeCamera() }
    }
    var heightPx = 0.0 {
        didSet { placeCamera() }
    }
    var size = CGSize.zero
    let root = Entity()
    let camera = Entity()
    let center = ModelEntity(mesh: .generateSphere(radius: 3), materials: [UnlitMaterial(color: .gray)])
    let nodes = NodeShape.Nodes()
    let pairLines = ArrowEntities(color: ArrowEntities.startVector)
    let refArrows = ArrowEntities(color: ArrowEntities.refVector)
    let nextLines = ArrowEntities(color: ArrowEntities.startVector, dot: Double(nodeRadius) * 0.3)
    let rings = StepRings()
    let ticks = TickEntities()
    let labels = LabelEntities()
    let lights = SceneEnvironment.Lights()
    let guides = GuideEntities()
    let sphere: Startup.SceneSphere?
    var flags = OverlayFlags.defaults()
    var selected = ""
    var lit = Builder.Lit()

    static let nodeRadius = Float(Geom.nodeRadius("PhiTheta"))
    static let litWiden = 1.35
    let r = Double(nodeRadius)

    init(viewpoint: Camera.Viewpoint, sphere: Startup.SceneSphere?) {
        self.viewpoint = viewpoint
        self.sphere = sphere
    }

    func open(_ m: Builder.Model, _ f: OverlayFlags.State) {
        model = m
        flags = f
        center.position = SIMD3<Float>(m.scene.sceneCenter)
        marks()
        m.r.each(m.scene.top, .nodes) { added(m.r.text($0)) }
        OverlayFlags.names.forEach(overlay)
        placeCamera()
    }

    func placeCamera() {
        let v = viewpoint
        let up = Camera.anglesToWorldOffset(1, v.up.phi, v.up.theta).normalize()
        camera.look(at: SIMD3<Float>(v.pivot), from: SIMD3<Float>(Camera.eyeOf(v)), upVector: SIMD3<Float>(up), relativeTo: nil)
        camera.components.set(PerspectiveCameraComponent(
            near: 0.1, far: 20000,
            fieldOfViewInDegrees: Float(Camera.fovDegForHeight(heightPx)),
            fieldOfViewOrientation: .vertical
        ))
        labels.place(v, Array(labels.labels.keys))
        guides.place(v)
    }

    func ring(_ id: String) {
        guard let model, let i = nodeAt[id], let n = model.drawnNode(id) else {
            return
        }
        let on = lit.nodes.contains(id), colour = model.colour(ofNode: id)
        rings.set(i, n.center, radius: on ? r * Self.litWiden : r, colour: colour ?? (on ? Builder.stepColourAt(model.r.number(model.steps.shown)) : nil))
    }

    func redraw() { nodeAt.keys.forEach(moved) }

    func switched(_ now: OverlayFlags.State) {
        let was = flags
        flags = now
        OverlayFlags.names.filter { was[$0] != now[$0] }.forEach(overlay)
    }

    func overlay(_ name: String) {
        switch name {
        case "labelsGlobal": labels.root.isEnabled = flags[name]
        case "nodeBody": nodes.showBody = flags[name]
        case "nodeRing":
            nodes.showRing = flags[name]
            rings.root.isEnabled = flags[name]
        case "phiTicks": ticks.phi.isEnabled = flags[name]
        case "thetaTicks": ticks.theta.isEnabled = flags[name]
        case "edgeVectors": break
        default:
            guides.show(sphere, nodeRadius: r, flags: flags, nodes: nodeAt.keys.compactMap { id in
                model?.drawnNode(id).map { PoleEntities.Node(id: id, center: $0.center, radius: r, selected: id == selected) }
            })
            guides.place(viewpoint)
        }
    }

    func select(_ id: String) {
        let was = selected
        selected = id
        guard was != id, flags["overlays"], flags["nodePoleSphere"], !flags["allPoleSpheres"] else {
            return
        }
        guides.poles.sphere(was, at: nil)
        guides.poles.sphere(id, at: model?.drawnNode(id)?.center)
        guides.place(viewpoint)
    }

    func light(_ now: Builder.Lit) {
        let was = lit
        lit = now
        for id in was.nodes.symmetricDifference(now.nodes) {
            guard nodeAt[id] != nil else {
                continue
            }
            ring(id)
            labels.chip(id, lit: now.nodes.contains(id))
            labels.place(viewpoint, [id])
        }
        was.links.symmetricDifference(now.links).forEach(turned)
    }

    func moved(_ id: String) {
        guard let i = nodeAt[id], let n = model?.drawnNode(id) else {
            return
        }
        nodes.set(i, n.center, radius: r, kind: "PhiTheta")
        ticks.set(i, n.center, nodeRadius: r)
        for (k, a) in n.refs.enumerated() {
            refArrows.set(n.refs.count * i + k, a.tilt(r))
        }
        labels.anchors[id] = n.center.add(Vectors.Vec3(0, r, 0))
        labels.place(viewpoint, [id])
        ring(id)
        guides.poles.move(id, n.center)
        if let model {
            model.r.each(model.node(id), .out, turned)
        }
    }

    func turned(_ link: Int) {
        guard let model, model.exists(link) else {
            dropped(link)
            return
        }
        if arrowAt[link] == nil {
            arrowAt[link] = freeArrows.popLast() ?? arrows
            arrows = max(arrows, arrowAt[link]! + 1)
        }
        let i = arrowAt[link]!, a = model.drawnArrow(link), on = lit.links.contains(link)
        pairLines.set(i, a.tilt(on ? r * Self.litWiden : r), colour: model.colour(link))
        nextLines.set(i, model.nextArrow(link)?.tilt(r), colour: model.colour(link))
        ring(a.a)
    }

    func dropped(_ link: Int) {
        guard let i = arrowAt.removeValue(forKey: link) else {
            return
        }
        pairLines.set(i, nil)
        nextLines.set(i, nil)
        freeArrows.append(i)
    }
}

extension SIMD3 where Scalar == Float {
    init(_ v: Vectors.Vec3) {
        self.init(Float(v.x), Float(v.y), Float(v.z))
    }
}
