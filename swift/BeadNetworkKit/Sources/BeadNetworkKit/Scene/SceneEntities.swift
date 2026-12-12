import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var drawn: Pairs.Drawn?
    var version = 0
    var shown = -1
    var viewpoint: Camera.Viewpoint
    var heightPx = 0.0
    var size = CGSize.zero
    var placed: (Camera.Viewpoint, Double)?
    let root = Entity()
    let camera = Entity()
    let center = ModelEntity(mesh: .generateSphere(radius: 3), materials: [UnlitMaterial(color: .gray)])
    let nodes = NodeShape.Nodes()
    var update: EventSubscription?
    let pairLines = ArrowEntities(color: ArrowEntities.startVector)
    let refArrows = ArrowEntities(color: ArrowEntities.refVector)
    let ticks = TickEntities()
    let labels = LabelEntities()
    let lights = SceneEnvironment.Lights()
    let guides = GuideEntities()
    let sphere: Startup.SceneSphere?
    var flags = OverlayFlags.defaults()
    var shownFlags: OverlayFlags.State?
    var selected = ""
    var shownSelected = ""

    static let nodeRadius = Float(Geom.nodeRadius("PhiTheta"))

    init(viewpoint: Camera.Viewpoint, sphere: Startup.SceneSphere?) {
        self.viewpoint = viewpoint
        self.sphere = sphere
    }

    func frame() {
        placeCamera()
        show()
    }

    func placeCamera() {
        if let p = placed, p.0 == viewpoint, p.1 == heightPx {
            return
        }
        placed = (viewpoint, heightPx)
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
        guard version != shown || shownFlags != flags || shownSelected != selected, let d = drawn else {
            return
        }
        shown = version
        shownFlags = flags
        shownSelected = selected
        center.position = SIMD3<Float>(d.sceneCenter)
        pairLines.show(d.tiltArrows(.start, size: Double(Self.nodeRadius)))
        refArrows.show(d.tiltArrows(.ref, size: Double(Self.nodeRadius)))
        ticks.show(d.ticks(nodeRadius: Double(Self.nodeRadius)).filter { flags[$0.theta ? "thetaTicks" : "phiTicks"] })
        labels.show(d, nodeRadius: Double(Self.nodeRadius))
        labels.root.isEnabled = flags["labelsGlobal"]
        labels.place(viewpoint)
        guides.show(sphere, nodeRadius: Double(Self.nodeRadius), flags: flags,
                    nodes: d.nodes.map { PoleEntities.Node(id: $0.id, center: $0.center, radius: Double(Self.nodeRadius), selected: $0.id == selected) })
        guides.place(viewpoint)
        nodes.showBody = flags["nodeBody"]
        nodes.showRing = flags["nodeRing"]
        nodes.show(d.nodes.map(\.center), radius: Double(Self.nodeRadius))
    }
}

extension SIMD3 where Scalar == Float {
    init(_ v: Vectors.Vec3) {
        self.init(Float(v.x), Float(v.y), Float(v.z))
    }
}
