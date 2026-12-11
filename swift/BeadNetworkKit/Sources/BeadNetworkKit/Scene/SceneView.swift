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

public struct SceneView: View {
    let scene: Startup.Scene
    let sphere: Startup.SceneSphere?
    @State private var entities: SceneEntities
    @State private var press: Orbit.Press?
    @State private var pinch: Orbit.Pinch?
    @State private var panning = false
    @State private var resume = false
    @State private var links: Builder.Model
    @State private var linksOpen = true
    @State private var source = clock.Source()
    @State private var flags: OverlayFlags.State

    public init(scene: Startup.Scene, reload: (@MainActor () -> Void)? = nil) {
        self.scene = scene
        sphere = Startup.loadSceneSphere(scene.path)
        _entities = State(initialValue: SceneEntities(viewpoint: Camera.loadSceneViewpoint(scene.path), sphere: sphere))
        _flags = State(initialValue: OverlayFlags.forScene(OverlayFlags.load(scene.path), Scenes.scene(for: scene.path)))
        let links = Builder.Model(scene: scene)
        links.reload = reload
        _links = State(initialValue: links)
    }

    func home() {
        guard let v = FitButton.home(centers.map { ($0, Double(SceneEntities.nodeRadius)) }, size: entities.size) else {
            return
        }
        entities.viewpoint = v
        Camera.persistViewpoint(scene.path, v)
    }

    var centers: [Vectors.Vec3] {
        entities.drawn?.nodes.map(\.center) ?? []
    }

    func orbit(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { g in
                if panning {
                    return
                }
                if press == nil {
                    let from = resume ? g.location : g.startLocation
                    resume = false
                    let view = Orbit.View(width: size.width, height: size.height)
                    press = Orbit.Press(entities.viewpoint, view, sphere, centers, from.x, from.y, onGrip: onGrip(view, from))
                }
                if let v = press?.apply(g.location.x, g.location.y) {
                    entities.viewpoint = v
                }
            }
            .onEnded { _ in
                resume = false
                press = nil
                Camera.persistViewpoint(scene.path, entities.viewpoint)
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
                panning = true
            },
            changed: { dx, dy in
                entities.viewpoint = Orbit.pan(entities.viewpoint, Orbit.View(width: size.width, height: size.height), dx, dy)
            },
            ended: {
                panning = false
                resume = true
                Camera.persistViewpoint(scene.path, entities.viewpoint)
            }
        )
    }
    #endif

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
                let targets = (entities.drawn?.nodes ?? []).map { NodeGrab.Target(id: $0.id, center: $0.center, radius: Double(SceneEntities.nodeRadius)) }
                entities.selected = NodeGrab.hit(entities.viewpoint, view, e.location.x, e.location.y, targets)?.id ?? ""
            }
    }

    func zoom(_ size: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { g in
                if pinch == nil {
                    let view = Orbit.View(width: size.width, height: size.height)
                    let targets = (entities.drawn?.nodes ?? []).map { NodeGrab.Target(id: $0.id, center: $0.center, radius: Double(SceneEntities.nodeRadius)) }
                    let node = NodeGrab.hit(entities.viewpoint, view, g.startLocation.x, g.startLocation.y, targets)
                    pinch = Orbit.Pinch(entities.viewpoint, centers, toward: node?.center)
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
                e.root.addChild(e.guides.root)
                e.root.addChild(e.nodes.root)
                e.root.addChild(e.camera)
                e.root.addChild(e.lights.root)
                e.lights.light(e.root)
                content.add(e.root)
                e.update = content.subscribe(to: SceneEvents.Update.self) { _ in
                    MainActor.assumeIsolated { e.frame() }
                }
            }
            .onChange(of: geo.size, initial: true) { _, s in
                entities.size = s
            }
            .onChange(of: geo.size.height, initial: true) { _, h in
                entities.heightPx = Double(h)
            }
            .gesture(orbit(geo.size).simultaneously(with: zoom(geo.size)))
            .simultaneousGesture(select(geo.size))
            #if canImport(UIKit)
            .gesture(pan(geo.size))
            #endif
        }
        .ignoresSafeArea()
        .overlay(alignment: .topLeading) {
            FitButton.Chip(action: home)
                .padding(16)
        }
    }

    public var body: some View {
        HStack(spacing: 0) {
            stage
                .overlay(alignment: .bottomLeading) {
                    Button(Builder.linksLabel) { linksOpen.toggle() }
                        .buttonStyle(.borderedProminent)
                        .padding(16)
                }
                .overlay(alignment: .bottomTrailing) {
                    if Scenes.scene(for: scene.path).overlaysDock {
                        OverlaysDock(path: scene.path, scene: Scenes.scene(for: scene.path), flags: $flags)
                            .padding(16)
                    }
                }
                .onChange(of: flags, initial: true) { _, f in
                    entities.flags = f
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
