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

public struct NetworkView: View {
    let network: Startup.Network
    let sphere: Startup.SceneSphere?
    @State private var entities: NetworkEntities
    @State private var press: Orbit.Press?
    @State private var pinch: Orbit.Pinch?
    @State private var held: NodeGrab.Held?
    @State private var orbiting = false
    @State private var panning = false
    @State private var resume = false
    @State private var source = clock.Source()
    @State private var flags: OverlayFlags.State
    @State private var selected = ""
    @State private var refused: String?
    @State private var placing: String?
    @State private var speed: Double
    let reload: (@MainActor () -> Void)?

    public init(network: Startup.Network, reload: (@MainActor () -> Void)? = nil) {
        self.reload = reload
        self.network = network
        let sphere = Startup.loadSceneSphere(network.path)
        self.sphere = sphere
        _entities = State(initialValue: NetworkEntities(viewpoint: Camera.loadSceneViewpoint(network.path), edgeEnds: network.edgeEnds, sphere: sphere))
        _flags = State(initialValue: OverlayFlags.forScene(OverlayFlags.load(network.path), Scenes.scene(for: network.path)))
        _speed = State(initialValue: Scenes.loadSpeed(network.path))
    }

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
        if let why = Dispatch.deleteNode(network.path, selected) {
            refused = why
            return
        }
        reload()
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
        if let why = Dispatch.createNode(network.path, kind: kind, drop: drop, nodes: entities.latest.nodes, center: center) {
            refused = why
            return
        }
        reload()
    }

    var palette: [String] {
        let s = Scenes.scene(for: network.path)
        guard s.editable, s.nodePalette || s.plusButton, reload != nil else {
            return []
        }
        return s.kinds
    }

    func zoom(_ size: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { g in
                if pinch == nil {
                    let view = Orbit.View(width: size.width, height: size.height)
                    let node = NodeGrab.hit(entities.viewpoint, view, g.startLocation.x, g.startLocation.y, NodeGrab.targets(entities.latest.nodes))
                    pinch = Orbit.Pinch(entities.viewpoint, entities.centers, toward: node?.center)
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
                e.root.addChild(e.vectors.root)
                e.root.addChild(e.guides.root)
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
            HStack(spacing: 8) {
                FitButton.Chip(action: home)
                if !palette.isEmpty {
                    Menu {
                        ForEach(palette, id: \.self) { k in
                            Button(k) { placing = k }
                        }
                    } label: {
                        Label("Nodes", systemImage: "plus")
                    }
                    .menuOrder(.fixed)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }
            }
            .padding(16)
        }
        .overlay(alignment: .bottomTrailing) {
            HStack(alignment: .bottom, spacing: 8) {
                if Scenes.scene(for: network.path).speedSlider && !Scenes.scene(for: network.path).overlaysDock {
                    SpeedPanel(speed: $speed)
                }
                OverlaysDock(path: network.path, scene: Scenes.scene(for: network.path), flags: $flags, speed: $speed)
            }
            .padding(16)
        }
        .overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 8) {
                if let placing {
                    HStack {
                        Text("Tap to place a \(placing) node")
                        Button("Cancel") { self.placing = nil }
                    }
                    .font(.callout)
                    .padding(8)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
                if let refused {
                    Text(refused)
                        .font(.callout)
                        .padding(8)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
                if !selected.isEmpty && Scenes.scene(for: network.path).editable && reload != nil {
                    Button("Delete \(selected)", role: .destructive, action: deleteSelected)
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.delete, modifiers: [])
                }
            }
            .padding(16)
        }
        .onChange(of: flags, initial: true) { _, f in
            entities.flags = f
        }
        .onChange(of: held != nil) { _, g in
            source.gesturing = g
        }
        .onChange(of: speed) { _, s in
            source.setSpeed(Speed.clockSpeed(s, Scenes.scene(for: network.path)))
            Speed.save(network.path, s)
        }
        .task {
            for k in network.kindInboxes {
                source.add(k) { .pulse($0) }
            }
            for a in network.animInboxes {
                source.add(a) { .pulse($0) }
            }
            source.setSpeed(Speed.clockSpeed(speed, Scenes.scene(for: network.path)))
            source.start()
            defer { source.stop() }
            for await v in network.published {
                let s = Trace.publish.beginInterval("publish")
                entities.latest.take(v)
                Trace.publish.endInterval("publish", s)
            }
        }
        .onDisappear {
            for t in network.tasks {
                t.cancel()
            }
        }
    }
}
