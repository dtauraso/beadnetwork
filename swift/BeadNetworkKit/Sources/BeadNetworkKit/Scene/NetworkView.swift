import SwiftUI
import RealityKit

public struct NetworkView: View {
    let network: Startup.Network
    let sphere: Startup.SceneSphere?
    @State var entities: NetworkEntities
    @State var press: Orbit.Press?
    @State var two: Orbit.TwoTouch?
    @State var held: NodeGrab.Held?
    @State var orbiting = false
    @State var panning = false
    @State var resume = false
    @State var source = clock.Source()
    @State var flags: OverlayFlags.State
    @State var selected = ""
    @State var refused: String?
    @State var placing: String?
    @State var speed: Double
    let reload: (@MainActor () -> Void)?

    public init(network: Startup.Network, reload: (@MainActor () -> Void)? = nil) {
        self.reload = reload
        self.network = network
        let sphere = Startup.sphere(network.live.doc.scene)
        self.sphere = sphere
        _entities = State(initialValue: NetworkEntities(viewpoint: Camera.loadSceneViewpoint(network.path), edgeEnds: network.edgeEnds, sphere: sphere))
        _flags = State(initialValue: OverlayFlags.forScene(OverlayFlags.load(network.path), Scenes.scene(for: network.path)))
        _speed = State(initialValue: Scenes.loadSpeed(network.path))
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
            .simultaneousGesture(fingers(geo.size))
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
                OverlaysDock(path: network.path, live: network.live, scene: Scenes.scene(for: network.path), flags: $flags, speed: $speed)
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
