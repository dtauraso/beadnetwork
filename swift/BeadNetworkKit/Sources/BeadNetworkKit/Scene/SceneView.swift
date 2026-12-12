import SwiftUI
import RealityKit

public struct SceneView: View {
    let scene: Startup.Scene
    let sphere: Startup.SceneSphere?
    @State var entities: SceneEntities
    @State var press: Orbit.Press?
    @State var two: Orbit.TwoTouch?
    @State var panning = false
    @State var resume = false
    @State private var links: Builder.Model
    @State private var source = clock.Source()
    @State private var flags: OverlayFlags.State
    @State private var dockFolded = false

    public init(scene: Startup.Scene, reload: (@MainActor () -> Void)? = nil) {
        self.scene = scene
        sphere = Startup.sphere(scene.live.doc.scene)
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

    var dockTabs: [Dock.Tab] {
        let s = Scenes.scene(for: scene.path)
        var tabs = [Dock.Tab(label: OverlayFlags.dockLabel, content: AnyView(OverlaysDock(path: scene.path, scene: s, flags: $flags)))]
        if s.anglesPill {
            tabs.append(Dock.Tab(label: TiltRing.label, content: AnyView(TiltRingSection(live: scene.live))))
        }
        tabs.append(Dock.Tab(label: Builder.linksLabel, content: AnyView(LinksPanel(model: links))))
        return tabs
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
            .background(Color(rgb: SceneEnvironment.background))
            .gesture(orbit(geo.size).simultaneously(with: zoom(geo.size)))
            .simultaneousGesture(select(geo.size))
            .simultaneousGesture(fingers(geo.size))
            #if canImport(UIKit)
            .gesture(pan(geo.size))
            #endif
        }
        .ignoresSafeArea()
        .overlay(alignment: .topLeading) {
            HStack(spacing: 8) {
                FitButton.Chip(action: home)
                DockToggle(path: scene.path, folded: $dockFolded)
            }
            .padding(16)
        }
    }

    public var body: some View {
        stage
            .onChange(of: flags, initial: true) { _, f in
                entities.flags = f
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Dock(path: scene.path, tabs: dockTabs, folded: $dockFolded)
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
