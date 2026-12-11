import SwiftUI
import RealityKit

@MainActor
final class SceneEntities {
    var drawn: Pairs.Drawn?
    var version = 0
    var shown = -1
    let root = Entity()
    let center = ModelEntity(mesh: .generateSphere(radius: 3), materials: [UnlitMaterial(color: .gray)])
    var nodes: [String: ModelEntity] = [:]
    var update: EventSubscription?

    static let nodeRadius: Float = 400 / 27
    let nodeMesh = MeshResource.generateSphere(radius: nodeRadius)
    let nodeMaterial = SimpleMaterial(color: .systemTeal, isMetallic: false)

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
    let sphere: Startup.SceneSphere?
    @State private var entities = SceneEntities()

    public init(scene: Startup.Scene) {
        self.scene = scene
        sphere = Startup.loadSceneSphere(scene.path)
    }

    public var body: some View {
        RealityView { content in
            content.camera = .virtual
            let e = entities
            e.root.addChild(e.center)
            e.root.addChild(camera())
            let light = DirectionalLight()
            light.look(at: .zero, from: [200, 300, 400], relativeTo: nil)
            e.root.addChild(light)
            content.add(e.root)
            e.update = content.subscribe(to: SceneEvents.Update.self) { _ in
                MainActor.assumeIsolated { e.show() }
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

    func camera() -> Entity {
        let at = SIMD3<Float>(sphere?.center ?? .zero)
        let reach = Float(max(sphere?.radius ?? 100, 1)) * 3
        let cam = Entity()
        cam.components.set(PerspectiveCameraComponent(near: 0.1, far: 20000, fieldOfViewInDegrees: 60))
        cam.look(at: at, from: at + [0, 0, reach], relativeTo: nil)
        return cam
    }
}
