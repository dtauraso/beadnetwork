import Foundation
import RealityKit

public enum BeadView {
    public static let ringColor: UInt32 = 0x000000
    public static let fill: [Int: UInt32] = [0: 0x000000, 1: 0xffffff]

    @MainActor
    final class Beads {
        let root = Entity()
        let bodies: [Int: NodeShape.Instanced]
        let ring: NodeShape.Instanced
        let radius: Double

        init(radius: Double = lattice.beadRadius, tubeRatio: Double = lattice.beadRingTubeRatio) {
            self.radius = radius
            var b: [Int: NodeShape.Instanced] = [:]
            for (v, c) in fill {
                b[v] = NodeShape.Instanced(mesh: (try? NodeShape.beadSphereMesh()) ?? .generateSphere(radius: 1), material: UnlitMaterial(color: NodeShape.color(c)))
            }
            bodies = b
            ring = NodeShape.Instanced(mesh: (try? NodeShape.ringMesh(tubeRatio, name: "bead-ring")) ?? .generateSphere(radius: 0), material: UnlitMaterial(color: NodeShape.color(ringColor)))
            for e in bodies.values {
                root.addChild(e.entity)
            }
            root.addChild(ring.entity)
        }

        func show(_ beads: [BeadAnimation.Shown]) {
            let drawn = beads.filter { fill[$0.value] != nil }
            let box = NodeShape.bounds(drawn.map(\.pos), pad: radius * (1 + lattice.beadRingTubeRatio))
            for (v, e) in bodies {
                e.show(drawn.filter { $0.value == v }.map { Ring.bodyInstanceMatrix($0.pos, radius) }, bounds: box)
            }
            let (phi, theta) = Ring.torusDefaultAxisAngles()
            ring.show(drawn.map { Ring.ringInstanceMatrix($0.pos, radius, phi, theta) }, bounds: box)
        }
    }
}
