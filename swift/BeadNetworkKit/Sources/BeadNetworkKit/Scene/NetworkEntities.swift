import SwiftUI
import RealityKit

@MainActor
final class NetworkEntities {
    let latest = Block.Latest()
    var viewpoint: Camera.Viewpoint
    var heightPx = 0.0
    var size = CGSize.zero
    var placed: (Camera.Viewpoint, Double)?
    var shownNodes = -1
    var shownBeads = -1
    let root = Entity()
    let camera = Entity()
    let nodes = NodeShape.Nodes()
    let lines = EdgeView.Lines()
    let beads = BeadView.Beads()
    let interior = BeadView.Beads(radius: Interior.beadR, tubeRatio: Interior.torusTubeFrac)
    let lights = SceneEnvironment.Lights()
    let vectors = ArrowEntities(color: EdgeVectors.color)
    let guides = GuideEntities()
    let edgeEnds: [Startup.EdgeEnds]
    let sphere: Startup.SceneSphere?
    var flags = OverlayFlags.defaults()
    var shownFlags: OverlayFlags.State?
    var selected = ""
    var shownSelected = ""
    var update: EventSubscription?

    init(viewpoint: Camera.Viewpoint, edgeEnds: [Startup.EdgeEnds], sphere: Startup.SceneSphere?) {
        self.viewpoint = viewpoint
        self.edgeEnds = edgeEnds
        self.sphere = sphere
        let group = ModelSortGroup(depthPass: nil)
        nodes.body.entity.components.set(ModelSortGroupComponent(group: group, order: 0))
        for e in interior.bodies.values.map(\.entity) + [interior.ring.entity] {
            e.components.set(ModelSortGroupComponent(group: group, order: 1))
        }
    }

    var centers: [Vectors.Vec3] {
        latest.nodes.keys.sorted().compactMap { latest.nodes[$0]?.center }
    }

    func frame() {
        placeCamera()
        if shownNodes != latest.nodesVersion || shownFlags != flags || shownSelected != selected {
            shownNodes = latest.nodesVersion
            shownFlags = flags
            shownSelected = selected
            let ids = latest.nodes.keys.sorted()
            nodes.showBody = flags["nodeBody"]
            nodes.showRing = flags["nodeRing"]
            vectors.show(flags["edgeVectors"] ? edgeEnds.compactMap { e in
                latest.nodes[e.src].flatMap { s in latest.nodes[e.dst].flatMap { EdgeVectors.arrow(s.center, $0.center) } }
            } : [])
            guides.show(sphere, nodeRadius: ids.first.flatMap { latest.nodes[$0]?.radius }, flags: flags,
                        nodes: ids.compactMap { id in latest.nodes[id].map { PoleEntities.Node(id: id, center: $0.center, radius: $0.radius, selected: id == selected) } })
            guides.place(viewpoint)
            nodes.show(ids.compactMap { latest.nodes[$0]?.center }, radii: ids.compactMap { latest.nodes[$0]?.radius })
            lines.show(latest.edges.keys.sorted().flatMap { latest.edges[$0] ?? [] })
            interior.show(latest.interior.keys.sorted().flatMap { id in
                (latest.interior[id] ?? []).compactMap { s in
                    latest.nodes[id].map { BeadAnimation.Shown(pos: $0.center.add(s.offset), value: s.value) }
                }
            })
        }
        if shownBeads != latest.beadsVersion {
            shownBeads = latest.beadsVersion
            beads.show(latest.beads.keys.sorted().flatMap { latest.beads[$0] ?? [] })
        }
    }

    func placeCamera() {
        if let p = placed, p.0 == viewpoint, p.1 == heightPx {
            return
        }
        placed = (viewpoint, heightPx)
        guides.place(viewpoint)
        let v = viewpoint
        let up = Camera.anglesToWorldOffset(1, v.up.phi, v.up.theta).normalize()
        camera.look(at: SIMD3<Float>(v.pivot), from: SIMD3<Float>(Camera.eyeOf(v)), upVector: SIMD3<Float>(up), relativeTo: nil)
        camera.components.set(PerspectiveCameraComponent(
            near: 0.1, far: 20000,
            fieldOfViewInDegrees: Float(Camera.fovDegForHeight(heightPx)),
            fieldOfViewOrientation: .vertical
        ))
    }
}
