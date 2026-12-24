import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var model: Builder.Model?
    var nodeAt: [String: Int] = [:]
    var arrowAt: [String: Int] = [:]
    var arrowsFrom: [String: [String]] = [:]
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
    let litLines = ArrowEntities(color: ArrowEntities.litVector)
    let litRings = NodeShape.Instanced(mesh: (try? NodeShape.ringMesh(name: "lit-ring")) ?? .generateSphere(radius: 0), material: UnlitMaterial(color: ArrowEntities.litVector))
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
        nodeAt = Dictionary(uniqueKeysWithValues: m.nodes.enumerated().map { ($1, $0) })
        let at = m.nodes.compactMap { m.drawnNode($0)?.center }
        nodes.show(at, radius: r, kind: "PhiTheta")
        litRings.show(at.map { litRing($0, false) }, bounds: NodeShape.bounds(at, pad: r * 2))
        for id in m.nodes {
            labels.chip(id, lit: lit.nodes.contains(id))
            moved(id)
        }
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

    func litRing(_ center: Vectors.Vec3, _ on: Bool) -> simd_float4x4 {
        let (phi, theta) = Ring.torusDefaultAxisAngles()
        return Ring.ringInstanceMatrix(center, on ? r * Self.litWiden : 0, phi, theta)
    }

    func switched(_ now: OverlayFlags.State) {
        let was = flags
        flags = now
        OverlayFlags.names.filter { was[$0] != now[$0] }.forEach(overlay)
    }

    func overlay(_ name: String) {
        switch name {
        case "labelsGlobal": labels.root.isEnabled = flags[name]
        case "nodeBody": nodes.showBody = flags[name]
        case "nodeRing": nodes.showRing = flags[name]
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
            guard let i = nodeAt[id], let n = model?.drawnNode(id) else {
                continue
            }
            litRings.set(i, litRing(n.center, now.nodes.contains(id)), pad: r * 2)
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
        ticks.set(i, n, of: nodeAt.count, nodeRadius: r)
        for (k, a) in n.refs.enumerated() {
            refArrows.set(n.refs.count * i + k, a.tilt(r))
        }
        labels.anchors[id] = n.center.add(Vectors.Vec3(0, r, 0))
        labels.place(viewpoint, [id])
        litRings.set(i, litRing(n.center, lit.nodes.contains(id)), pad: r * 2)
        guides.poles.move(id, n.center)
        arrowsFrom[id]?.forEach(turned)
    }

    func turned(_ name: String) {
        let a = model?.shows(name) == true ? model?.drawnArrow(name) : nil
        if arrowAt[name] == nil, let a {
            arrowAt[name] = arrowAt.count
            arrowsFrom[a.a, default: []].append(name)
        }
        guard let i = arrowAt[name] else {
            return
        }
        let on = lit.links.contains(name)
        pairLines.set(i, on ? nil : a?.tilt(r))
        litLines.set(i, on ? a?.tilt(r * Self.litWiden) : nil)
    }
}

extension SIMD3 where Scalar == Float {
    init(_ v: Vectors.Vec3) {
        self.init(Float(v.x), Float(v.y), Float(v.z))
    }
}
