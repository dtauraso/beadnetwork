import Foundation
import RealityKit

@MainActor
final class GuideEntities {
    static let torusColor: UInt32 = 0xcc8844
    static let torusOpacity: Float = 0.4
    static let handholdColor: UInt32 = 0xcc8844
    static let handholdEmissiveIntensity: Float = 0.6
    static let handholdOpacity: Float = 0.9
    static let handholdRadiusRatio = 0.04
    static let handholdMinRadius = 3.0
    static let angles = [0, Double.pi / 2, Double.pi, 3 * Double.pi / 2]

    let root = Entity()
    let tori = Entity()
    let handholds = Entity()
    let poles = PoleEntities()
    var shown: Key?

    struct Key: Hashable {
        var center: Vectors.Vec3
        var radius: Double
        var tube: Double
    }

    init() {
        root.addChild(tori)
        root.addChild(handholds)
        root.addChild(poles.root)
    }

    static func torusMaterial() -> UnlitMaterial {
        var m = UnlitMaterial(color: NodeShape.color(torusColor))
        m.blending = .transparent(opacity: .init(floatLiteral: torusOpacity))
        m.writesDepth = false
        return m
    }

    static func handholdMaterial() -> PhysicallyBasedMaterial {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: NodeShape.color(handholdColor))
        m.emissiveColor = .init(color: NodeShape.color(handholdColor))
        m.emissiveIntensity = handholdEmissiveIntensity
        m.blending = .transparent(opacity: .init(floatLiteral: handholdOpacity))
        return m
    }

    func show(_ sphere: Startup.SceneSphere?, nodeRadius: Double?, flags: OverlayFlags.State, nodes: [PoleEntities.Node]) {
        let on = flags["overlays"] && sphere != nil && nodeRadius != nil
        root.isEnabled = on
        guard on, let sphere, let nodeRadius else {
            return
        }
        let key = Key(center: sphere.center, radius: sphere.radius.rounded(), tube: (Self.navTubeR(nodeRadius) * 10).rounded() / 10)
        if key != shown {
            shown = key
            build(key)
        }
        tori.isEnabled = flags["tori"]
        handholds.isEnabled = flags["handholds"]
        poles.show(flags, sceneCenter: sphere.center, sceneScale: key.radius, nodes: nodes)
    }

    static func gripPoints(_ sphere: Startup.SceneSphere) -> (points: [Vectors.Vec3], radius: Double) {
        let r = sphere.radius.rounded()
        let points = angles.flatMap { a in
            [Vectors.Vec3(r * cos(a), r * sin(a), 0), Vectors.Vec3(r * cos(a), 0, r * sin(a))]
        }
        return (points.map { sphere.center.add($0) }, max(r * handholdRadiusRatio, handholdMinRadius))
    }

    static func navTubeR(_ nodeRadius: Double) -> Double {
        max(0.5, nodeRadius * 0.08)
    }

    func place(_ v: Camera.Viewpoint) {
        let b = Camera.basisFromViewpoint(v.pos, v.up)
        poles.place(simd_quatf(simd_float3x3(SIMD3<Float>(b.refX), SIMD3<Float>(b.refY), SIMD3<Float>(b.pole))))
    }

    func build(_ k: Key) {
        tori.children.removeAll()
        handholds.children.removeAll()
        tori.position = SIMD3<Float>(k.center)
        handholds.position = SIMD3<Float>(k.center)
        guard k.radius > 0, let mesh = try? NodeShape.ringMesh(k.tube / k.radius, name: "scene-torus", nu: 96, nv: 12) else {
            return
        }
        let flat = Transform(rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
        for rotation in [Transform.identity, flat] {
            let t = ModelEntity(mesh: mesh, materials: [Self.torusMaterial()])
            t.transform = rotation
            t.scale = SIMD3<Float>(repeating: Float(k.radius))
            tori.addChild(t)
        }
        let r = max(k.radius * Self.handholdRadiusRatio, Self.handholdMinRadius)
        let sphere = MeshResource.generateSphere(radius: Float(r))
        let material = Self.handholdMaterial()
        for rotation in [Transform.identity, flat] {
            let ring = Entity()
            ring.transform = rotation
            for a in Self.angles {
                let h = ModelEntity(mesh: sphere, materials: [material])
                h.position = SIMD3<Float>(Float(k.radius * cos(a)), Float(k.radius * sin(a)), 0)
                ring.addChild(h)
            }
            handholds.addChild(ring)
        }
    }
}
