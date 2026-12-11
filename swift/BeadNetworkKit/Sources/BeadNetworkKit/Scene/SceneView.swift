import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var drawn: Pairs.Drawn?
    var version = 0
    var shown = -1
    var viewpoint: Camera.Viewpoint
    var heightPx = 0.0
    var placed: (Camera.Viewpoint, Double)?
    let root = Entity()
    let camera = Entity()
    let center = ModelEntity(mesh: .generateSphere(radius: 3), materials: [UnlitMaterial(color: .gray)])
    var nodes: [String: ModelEntity] = [:]
    var update: EventSubscription?
    let pairLines = ArrowEntities(color: ArrowEntities.startVector)
    let refArrows = ArrowEntities(color: ArrowEntities.refVector)
    let ticks = TickEntities()
    let labels = LabelEntities()

    static let nodeRadius: Float = 400 / 27
    let nodeMesh = MeshResource.generateSphere(radius: nodeRadius)
    let nodeMaterial = SimpleMaterial(color: .systemTeal, isMetallic: false)

    init(viewpoint: Camera.Viewpoint) {
        self.viewpoint = viewpoint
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
    }

    func show() {
        guard version != shown, let d = drawn else {
            return
        }
        shown = version
        center.position = SIMD3<Float>(d.sceneCenter)
        pairLines.show(d.tiltArrows(.start, size: Double(Self.nodeRadius)))
        refArrows.show(d.tiltArrows(.ref, size: Double(Self.nodeRadius)))
        ticks.show(d.ticks(nodeRadius: Double(Self.nodeRadius)))
        labels.show(d, nodeRadius: Double(Self.nodeRadius))
        labels.place(viewpoint)
        var seen = Set<String>()
        for n in d.nodes {
            seen.insert(n.id)
            let e = nodes[n.id] ?? {
                let e = ModelEntity(mesh: nodeMesh, materials: [nodeMaterial])
                e.name = "node-" + n.id
                root.addChild(e)
                nodes[n.id] = e
                return e
            }()
            e.position = SIMD3<Float>(n.center)
        }
        for (id, e) in nodes where !seen.contains(id) {
            e.removeFromParent()
            nodes[id] = nil
        }
    }
}

extension SIMD3 where Scalar == Float {
    init(_ v: Vectors.Vec3) {
        self.init(Float(v.x), Float(v.y), Float(v.z))
    }
}

public struct SceneView: View {
    let scene: Startup.Scene
    let sphere: Startup.SceneSphere?
    @State private var entities: SceneEntities
    @State private var press: Orbit.Press?
    @State private var pinch: Orbit.Pinch?
    @State private var links: Builder.Model
    @State private var linksOpen = true
    @State private var source = clock.Source()

    public init(scene: Startup.Scene, reload: (@MainActor () -> Void)? = nil) {
        self.scene = scene
        sphere = Startup.loadSceneSphere(scene.path)
        _entities = State(initialValue: SceneEntities(viewpoint: Camera.loadSceneViewpoint(scene.path)))
        let links = Builder.Model(scene: scene)
        links.reload = reload
        _links = State(initialValue: links)
    }

    var centers: [Vectors.Vec3] {
        entities.drawn?.nodes.map(\.center) ?? []
    }

    func orbit(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { g in
                if press == nil {
                    press = Orbit.Press(entities.viewpoint, Orbit.View(width: size.width, height: size.height), sphere, centers, g.startLocation.x, g.startLocation.y)
                }
                if let v = press?.apply(g.location.x, g.location.y) {
                    entities.viewpoint = v
                }
            }
            .onEnded { _ in
                press = nil
                Camera.persistViewpoint(scene.path, entities.viewpoint)
            }
    }

    var zoom: some Gesture {
        MagnifyGesture()
            .onChanged { g in
                if pinch == nil {
                    pinch = Orbit.Pinch(entities.viewpoint, centers)
                }
                if let p = pinch {
                    entities.viewpoint = p.apply(g.magnification)
                }
            }
            .onEnded { _ in
                pinch = nil
                Camera.persistViewpoint(scene.path, entities.viewpoint)
            }
    }

    var stage: some View {
        GeometryReader { geo in
            RealityView { content in
                content.camera = .virtual
                let e = entities
                e.root.addChild(e.center)
                e.root.addChild(e.pairLines.root)
                e.root.addChild(e.refArrows.root)
                e.root.addChild(e.ticks.root)
                e.root.addChild(e.labels.root)
                e.root.addChild(e.camera)
                let light = DirectionalLight()
                light.look(at: .zero, from: [200, 300, 400], relativeTo: nil)
                e.root.addChild(light)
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
    }

    public var body: some View {
        HStack(spacing: 0) {
            stage
                .overlay(alignment: .bottomLeading) {
                    Button(Builder.linksLabel) { linksOpen.toggle() }
                        .buttonStyle(.borderedProminent)
                        .padding(16)
                }
            if linksOpen {
                LinksPanel(model: links)
                    .frame(width: 380)
            }
        }
        .task {
            let (pulses, inbox) = AsyncStream.makeStream(of: clock.Pulse.self)
            source.add(inbox) { $0 }
            source.start()
            defer { source.stop() }
            for await p in pulses {
                links.pulse(p)
            }
        }
        .task {
            for await d in scene.drawn {
                entities.drawn = d
                entities.version += 1
                await links.refresh()
            }
        }
    }
}
