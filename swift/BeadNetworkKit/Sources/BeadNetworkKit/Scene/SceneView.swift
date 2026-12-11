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
    }

    func show() {
        guard version != shown, let d = drawn else {
            return
        }
        shown = version
        center.position = SIMD3<Float>(d.sceneCenter)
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
    @State private var entities: SceneEntities

    public init(scene: Startup.Scene) {
        self.scene = scene
        _entities = State(initialValue: SceneEntities(viewpoint: Camera.loadSceneViewpoint(scene.path)))
    }

    public var body: some View {
        GeometryReader { geo in
            RealityView { content in
                content.camera = .virtual
                let e = entities
                e.root.addChild(e.center)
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
        }
        .ignoresSafeArea()
        .task {
            for await d in scene.drawn {
                entities.drawn = d
                entities.version += 1
            }
        }
    }
}
