import Foundation
import RealityKit

public enum NodeShape {
    public static let ringTubeRatio = Geom.nodeRingTubeRatio
    public static let ringSurfaceNu = 32
    public static let ringSurfaceNv = 8
    public static let ringRoughness: Float = 0.6

    @MainActor
    static func ringMesh(_ tubeRatio: Double = ringTubeRatio, name: String = "node-ring", nu: Int = ringSurfaceNu, nv: Int = ringSurfaceNv) throws -> MeshResource {
        let pts = Ring.canonicalTorusSurfacePoints(tubeRatio, nu, nv).map { SIMD3<Float>($0) }
        var indices: [UInt32] = []
        for j in 0..<nv {
            let jn = (j + 1) % nv
            for i in 0..<nu {
                let inx = (i + 1) % nu
                let a0 = UInt32(j * nu + i), a1 = UInt32(j * nu + inx)
                let b0 = UInt32(jn * nu + i), b1 = UInt32(jn * nu + inx)
                indices += [a0, b0, a1, a1, b0, b1]
            }
        }
        var normals = [SIMD3<Float>](repeating: .zero, count: pts.count)
        for t in stride(from: 0, to: indices.count, by: 3) {
            let a = Int(indices[t]), b = Int(indices[t + 1]), c = Int(indices[t + 2])
            let n = simd_cross(pts[b] - pts[a], pts[c] - pts[a])
            normals[a] += n
            normals[b] += n
            normals[c] += n
        }
        var d = MeshDescriptor(name: name)
        d.positions = MeshBuffer(pts)
        d.normals = MeshBuffer(normals.map { simd_normalize($0) })
        d.primitives = .triangles(indices)
        return try MeshResource.generate(from: [d])
    }

    @MainActor
    final class Instanced {
        let entity: ModelEntity
        var data: LowLevelInstanceData?

        init(mesh: MeshResource, material: any Material) {
            entity = ModelEntity(mesh: mesh, materials: [material])
        }

        func show(_ transforms: [simd_float4x4], bounds: BoundingBox) {
            if data == nil || data!.instanceCapacity < transforms.count {
                data = try? LowLevelInstanceData(instanceCount: transforms.count, instanceCapacity: max(16, transforms.count * 2))
            }
            guard let data else { return }
            data.instanceCount = transforms.count
            data.withMutableTransforms { out in
                for (i, m) in transforms.enumerated() {
                    out[i] = m
                }
            }
            var c = MeshInstancesComponent()
            c[partIndex: 0] = MeshInstancesComponent.Part(data: data, bounds: bounds)
            entity.components.set(c)
            entity.isEnabled = !transforms.isEmpty
        }
    }

    @MainActor
    final class Nodes {
        let root = Entity()
        let body: Instanced
        let ring: Instanced
        var showBody = true
        var showRing = true

        init() {
            body = Instanced(mesh: .generateSphere(radius: 1), material: bodyMaterial())
            ring = Instanced(mesh: (try? ringMesh()) ?? .generateSphere(radius: 0), material: ringMaterial())
            root.addChild(body.entity)
            root.addChild(ring.entity)
        }

        func show(_ centers: [Vectors.Vec3], radius: Double) {
            show(centers, radii: centers.map { _ in radius })
        }

        func show(_ centers: [Vectors.Vec3], radii: [Double]) {
            let (phi, theta) = Ring.torusDefaultAxisAngles()
            let box = bounds(centers, pad: (radii.max() ?? 0) * (1 + ringTubeRatio))
            body.show(showBody ? zip(centers, radii).map { Ring.bodyInstanceMatrix($0, $1) } : [], bounds: box)
            ring.show(showRing ? zip(centers, radii).map { Ring.ringInstanceMatrix($0, $1, phi, theta) } : [], bounds: box)
        }
    }

    static func bounds(_ points: [Vectors.Vec3], pad: Double) -> BoundingBox {
        if points.isEmpty {
            return BoundingBox()
        }
        var lo = SIMD3<Float>(repeating: .infinity), hi = SIMD3<Float>(repeating: -.infinity)
        for c in points {
            lo = simd_min(lo, SIMD3<Float>(c))
            hi = simd_max(hi, SIMD3<Float>(c))
        }
        let p = SIMD3<Float>(repeating: Float(pad))
        return BoundingBox(min: lo - p, max: hi + p)
    }
}
