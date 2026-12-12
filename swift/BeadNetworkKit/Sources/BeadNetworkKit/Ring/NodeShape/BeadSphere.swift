import Foundation
import RealityKit

extension NodeShape {
    public static let beadSphereNu = 16
    public static let beadSphereNv = 10

    @MainActor
    static func beadSphereMesh(nu: Int = beadSphereNu, nv: Int = beadSphereNv) throws -> MeshResource {
        var pts: [SIMD3<Float>] = []
        for j in 0...nv {
            let phi = Float.pi * Float(j) / Float(nv)
            for i in 0...nu {
                let theta = 2 * Float.pi * Float(i) / Float(nu)
                pts.append(SIMD3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)))
            }
        }
        var indices: [UInt32] = []
        let row = nu + 1
        for j in 0..<nv {
            for i in 0..<nu {
                let a0 = UInt32(j * row + i), a1 = UInt32(j * row + i + 1)
                let b0 = UInt32((j + 1) * row + i), b1 = UInt32((j + 1) * row + i + 1)
                indices += [a0, a1, b0, a1, b1, b0]
            }
        }
        var d = MeshDescriptor(name: "bead-sphere")
        d.positions = MeshBuffer(pts)
        d.normals = MeshBuffer(pts)
        d.primitives = .triangles(indices)
        return try MeshResource.generate(from: [d])
    }
}
