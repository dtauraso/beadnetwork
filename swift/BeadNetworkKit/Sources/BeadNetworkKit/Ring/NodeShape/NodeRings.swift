import Foundation
import RealityKit

public enum NodeShape {
    public static let ringTubeRatio = Geom.nodeRingTubeRatio
    public static let ringSurfaceNu = 32
    public static let ringSurfaceNv = 64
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
        d.textureCoordinates = MeshBuffer((0..<nv).flatMap { j in
            [SIMD2<Float>](repeating: SIMD2(Float(rimCoord(tubeRatio, j, nv)), 0.5), count: nu)
        })
        d.primitives = .triangles(indices)
        return try MeshResource.generate(from: [d])
    }

    @MainActor
    final class Instanced {
        let entity: ModelEntity
        var data: LowLevelInstanceData?
        var shown: [simd_float4x4] = []
        var box: BoundingBox?
        var on = true {
            didSet { entity.isEnabled = on && !shown.isEmpty }
        }

        init(mesh: MeshResource, material: any Material) {
            entity = ModelEntity(mesh: mesh, materials: [material])
        }

        func show(_ transforms: [simd_float4x4], bounds: BoundingBox) {
            if data == nil || data!.instanceCapacity < transforms.count {
                data = try? LowLevelInstanceData(instanceCount: transforms.count, instanceCapacity: max(16, transforms.count * 2))
                shown = []
                box = nil
            }
            guard let data else { return }
            let changed = transforms.indices.filter { $0 >= shown.count || transforms[$0] != shown[$0] }
            let resized = shown.count != transforms.count
            if resized {
                data.instanceCount = transforms.count
            }
            if !changed.isEmpty {
                data.withMutableTransforms { out in
                    for i in changed {
                        out[i] = transforms[i]
                    }
                }
            }
            shown = transforms
            if resized || box != bounds {
                fit(data, bounds)
            }
        }

        func set(_ i: Int, _ m: simd_float4x4, pad: Double) {
            guard let data, let box, i < shown.count, shown[i] != m else {
                return
            }
            shown[i] = m
            data.withMutableTransforms { $0[i] = m }
            let at = SIMD3(m.columns.3.x, m.columns.3.y, m.columns.3.z), p = SIMD3<Float>(repeating: Float(pad))
            let grown = box.union(BoundingBox(min: at - p, max: at + p))
            if grown != box {
                fit(data, grown)
            }
        }

        func fit(_ data: LowLevelInstanceData, _ bounds: BoundingBox) {
            box = bounds
            var c = MeshInstancesComponent()
            c[partIndex: 0] = MeshInstancesComponent.Part(data: data, bounds: bounds)
            entity.components.set(c)
            entity.isEnabled = on && !shown.isEmpty
        }
    }

    @MainActor
    final class Nodes {
        let root = Entity()
        var kinds: [String: (body: Instanced, ring: Instanced)] = [:]
        var showBody = true {
            didSet { kinds.values.forEach { $0.body.on = showBody } }
        }
        var showRing = true {
            didSet { kinds.values.forEach { $0.ring.on = showRing } }
        }
        var bodySort: ModelSortGroupComponent?
        let sphere = MeshResource.generateSphere(radius: 1)
        let ringShape = (try? ringMesh()) ?? .generateSphere(radius: 0)

        func shapes(_ kind: String) -> (body: Instanced, ring: Instanced) {
            if let k = kinds[kind] {
                return k
            }
            let c = colors(kind)
            let k = (body: Instanced(mesh: sphere, material: bodyMaterial(c.fill)), ring: Instanced(mesh: ringShape, material: ringMaterial(c.stroke)))
            if let bodySort {
                k.body.entity.components.set(bodySort)
            }
            k.body.on = showBody
            k.ring.on = showRing
            root.addChild(k.body.entity)
            root.addChild(k.ring.entity)
            kinds[kind] = k
            return k
        }

        func show(_ centers: [Vectors.Vec3], radius: Double, kind: String) {
            show(centers.map { (center: $0, radius: radius, kind: kind) })
        }

        func set(_ i: Int, _ center: Vectors.Vec3, radius: Double, kind: String) {
            let (phi, theta) = Ring.torusDefaultAxisAngles()
            let k = shapes(kind), pad = radius * (1 + ringTubeRatio)
            k.body.put(i, Ring.bodyInstanceMatrix(center, radius), pad: pad)
            k.ring.put(i, Ring.ringInstanceMatrix(center, radius, phi, theta), pad: pad)
        }

        func show(_ nodes: [(center: Vectors.Vec3, radius: Double, kind: String)]) {
            let (phi, theta) = Ring.torusDefaultAxisAngles()
            let box = bounds(nodes.map(\.center), pad: (nodes.map(\.radius).max() ?? 0) * (1 + ringTubeRatio))
            for kind in Set(nodes.map(\.kind)).union(kinds.keys) {
                let k = shapes(kind)
                let mine = nodes.filter { $0.kind == kind }
                k.body.show(mine.map { Ring.bodyInstanceMatrix($0.center, $0.radius) }, bounds: box)
                k.ring.show(mine.map { Ring.ringInstanceMatrix($0.center, $0.radius, phi, theta) }, bounds: box)
            }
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
