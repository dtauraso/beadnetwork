import SwiftUI
import RealityKit

@MainActor
final class NetworkEntities {
    let latest = Block.Latest()
    var viewpoint: Camera.Viewpoint
    var heightPx = 0.0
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
    var update: EventSubscription?

    init(viewpoint: Camera.Viewpoint) {
        self.viewpoint = viewpoint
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
        if shownNodes != latest.nodesVersion {
            shownNodes = latest.nodesVersion
            let ids = latest.nodes.keys.sorted()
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

public struct NetworkView: View {
    let network: Startup.Network
    let sphere: Startup.SceneSphere?
    @State private var entities: NetworkEntities
    @State private var press: Orbit.Press?
    @State private var pinch: Orbit.Pinch?
    @State private var held: NodeGrab.Held?
    @State private var orbiting = false
    @State private var source = clock.Source()

    public init(network: Startup.Network) {
        self.network = network
        sphere = Startup.loadSceneSphere(network.path)
        _entities = State(initialValue: NetworkEntities(viewpoint: Camera.loadSceneViewpoint(network.path)))
    }

    func orbit(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { g in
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
                    press = Orbit.Press(entities.viewpoint, view, sphere, entities.centers, g.startLocation.x, g.startLocation.y)
                }
                if let v = press?.apply(g.location.x, g.location.y) {
                    entities.viewpoint = v
                }
            }
            .onEnded { _ in
                if held != nil {
                    held = nil
                    return
                }
                orbiting = false
                press = nil
                Camera.persistViewpoint(network.path, entities.viewpoint)
            }
    }

    var zoom: some Gesture {
        MagnifyGesture()
            .onChanged { g in
                if pinch == nil {
                    pinch = Orbit.Pinch(entities.viewpoint, entities.centers)
                }
                if let p = pinch {
                    entities.viewpoint = p.apply(g.magnification)
                }
            }
            .onEnded { _ in
                pinch = nil
                Camera.persistViewpoint(network.path, entities.viewpoint)
            }
    }

    public var body: some View {
        GeometryReader { geo in
            RealityView { content in
                content.camera = .virtual
                let e = entities
                e.root.addChild(e.nodes.root)
                e.root.addChild(e.lines.root)
                e.root.addChild(e.beads.root)
                e.root.addChild(e.interior.root)
                e.root.addChild(e.camera)
                e.root.addChild(e.lights.root)
                e.lights.light(e.root)
                content.add(e.root)
                e.update = content.subscribe(to: SceneEvents.Update.self) { _ in
                    MainActor.assumeIsolated { e.frame() }
                }
            }
            .onChange(of: geo.size.height, initial: true) { _, h in
                entities.heightPx = Double(h)
            }
            .gesture(orbit(geo.size).simultaneously(with: zoom))
        }
        .ignoresSafeArea()
        .task {
            for k in network.kindInboxes {
                source.add(k) { .pulse($0) }
            }
            for a in network.animInboxes {
                source.add(a) { .pulse($0) }
            }
            source.setSpeed(Scenes.loadSpeed(network.path))
            source.start()
            defer { source.stop() }
            for await v in network.published {
                entities.latest.take(v)
            }
        }
        .onDisappear {
            for t in network.tasks {
                t.cancel()
            }
        }
    }
}
