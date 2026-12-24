import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var model: Builder.Model?
    var version = 0
    var shown = -1
    var nodeAt: [String: Int] = [:]
    var arrowAt: [String: Int] = [:]
    var arrowsFrom: [String: [String]] = [:]
    var litAt: [String: Int] = [:]
    var viewpoint: Camera.Viewpoint
    var heightPx = 0.0
    var size = CGSize.zero
    let root = Entity()
    let camera = Entity()
    let center = ModelEntity(mesh: .generateSphere(radius: 3), materials: [UnlitMaterial(color: .gray)])
    let nodes = NodeShape.Nodes()
    var update: EventSubscription?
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
    var shownFlags: OverlayFlags.State?
    var selected = ""
    var shownSelected = ""
    var lit = Builder.Lit()
    var shownLit: Builder.Lit?

    static let nodeRadius = Float(Geom.nodeRadius("PhiTheta"))
    static let litWiden = 1.35

    init(viewpoint: Camera.Viewpoint, sphere: Startup.SceneSphere?) {
        self.viewpoint = viewpoint
        self.sphere = sphere
    }

    func frame() {
        placeCamera()
        show()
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
        labels.place(v)
        guides.place(v)
    }

    func show() {
        guard version != shown || shownFlags != flags || shownSelected != selected || shownLit != lit, let d = model?.drawn else {
            return
        }
        shown = version
        shownFlags = flags
        shownSelected = selected
        shownLit = lit
        center.position = SIMD3<Float>(d.sceneCenter)
        let r = Double(Self.nodeRadius)
        nodeAt = Dictionary(uniqueKeysWithValues: d.nodes.enumerated().map { ($1.id, $0) })
        arrowAt = Dictionary(uniqueKeysWithValues: d.arrows.enumerated().map { ($1.link, $0) })
        arrowsFrom = Dictionary(grouping: d.arrows, by: \.a).mapValues { $0.map(\.link) }
        pairLines.show(d.arrows.map { lit.links.contains($0.link) ? nil : $0.tilt(r) })
        litLines.show(d.arrows.map { lit.links.contains($0.link) ? $0.tilt(r * Self.litWiden) : nil })
        refArrows.show(d.nodes.flatMap { $0.refs.map { $0.tilt(r) } })
        ticks.show(d.nodes, nodeRadius: r, flags: flags)
        labels.show(d, nodeRadius: Double(Self.nodeRadius), lit: lit.nodes)
        labels.root.isEnabled = flags["labelsGlobal"]
        labels.place(viewpoint)
        guides.show(sphere, nodeRadius: Double(Self.nodeRadius), flags: flags,
                    nodes: d.nodes.map { PoleEntities.Node(id: $0.id, center: $0.center, radius: Double(Self.nodeRadius), selected: $0.id == selected) })
        guides.place(viewpoint)
        nodes.showBody = flags["nodeBody"]
        nodes.showRing = flags["nodeRing"]
        nodes.show(d.nodes.map(\.center), radius: Double(Self.nodeRadius), kind: "PhiTheta")
        let on = d.nodes.filter { lit.nodes.contains($0.id) }
        litAt = Dictionary(uniqueKeysWithValues: on.enumerated().map { ($1.id, $0) })
        litRings.show(on.map { Self.litRing($0.center) }, bounds: NodeShape.bounds(on.map(\.center), pad: r * 2))
    }

    static func litRing(_ center: Vectors.Vec3) -> simd_float4x4 {
        let (phi, theta) = Ring.torusDefaultAxisAngles()
        return Ring.ringInstanceMatrix(center, Double(nodeRadius) * litWiden, phi, theta)
    }

    func moved(_ id: String) {
        guard version == shown, let i = nodeAt[id], let n = model?.drawnNode(id) else {
            return
        }
        let r = Double(Self.nodeRadius)
        if !ticks.set(n, nodeRadius: r) {
            version += 1
            return
        }
        nodes.set(i, n.center, radius: r, kind: "PhiTheta")
        for (k, a) in n.refs.enumerated() {
            refArrows.set(n.refs.count * i + k, a.tilt(r))
        }
        labels.anchor(n, nodeRadius: r)
        if let l = litAt[id] {
            litRings.set(l, Self.litRing(n.center), pad: r * 2)
        }
        guides.poles.move(id, n.center)
        for name in arrowsFrom[id] ?? [] {
            turned(name)
        }
    }

    func turned(_ name: String) {
        guard version == shown, let i = arrowAt[name], let a = model?.drawnArrow(name) else {
            return
        }
        let on = shownLit?.links.contains(name) == true, r = Double(Self.nodeRadius)
        (on ? litLines : pairLines).set(i, a.tilt(on ? r * Self.litWiden : r))
    }
}

extension SIMD3 where Scalar == Float {
    init(_ v: Vectors.Vec3) {
        self.init(Float(v.x), Float(v.y), Float(v.z))
    }
}
