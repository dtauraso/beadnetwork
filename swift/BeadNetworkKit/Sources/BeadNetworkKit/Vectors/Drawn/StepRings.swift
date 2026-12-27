import RealityKit

@MainActor
final class StepRings {
    static let tube = NodeShape.ringTubeRatio * 1.35
    let root = Entity()
    let rings: [NodeShape.Instanced]

    init() {
        let mesh = (try? NodeShape.ringMesh(Self.tube, name: "step-ring")) ?? .generateSphere(radius: 0)
        rings = Builder.stepHexes.map { NodeShape.Instanced(mesh: mesh, material: UnlitMaterial(color: NodeShape.color($0))) }
        rings.forEach { root.addChild($0.entity) }
    }

    func set(_ i: Int, _ center: Vectors.Vec3, radius: Double, colour: Int?) {
        let (phi, theta) = Ring.torusDefaultAxisAngles()
        for (k, ring) in rings.enumerated() {
            ring.put(i, Ring.ringInstanceMatrix(center, k == colour ? radius : 0, phi, theta), pad: radius * 2)
        }
    }
}
