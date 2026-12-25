import Foundation
import RealityKit

public enum TickMarks {
    public typealias Vec3 = Vectors.Vec3

    public struct Tick: Sendable, Hashable {
        public var from: Vec3
        public var to: Vec3
        public var theta: Bool
    }

    static let nodeRingTubeRatio = Geom.nodeRingTubeRatio
    static let arrowRingDiskTheta = 0.0

    public static func ticks(_ center: Vec3, nodeRadius: Double, count: Int) -> [Tick] {
        let reach = nodeRadius * (1 - nodeRingTubeRatio)
        func tick(_ dir: Vec3, _ theta: Bool) -> Tick {
            Tick(from: center, to: center.add(dir.scale(reach)), theta: theta)
        }
        var out: [Tick] = []
        for i in 0..<max(count, 0) {
            let phi = 2 * Double.pi * Double(i) / Double(count)
            out.append(tick(Camera.anglesToWorldOffset(1, phi, arrowRingDiskTheta).normalize(), false))
        }
        for i in 0..<max(count, 0) {
            let theta = 2 * Double.pi * Double(i) / Double(count)
            out.append(tick(Vec3(cos(theta), 0, sin(theta)), true))
        }
        return out
    }
}

@MainActor
final class TickEntities {
    struct Shape: Hashable {
        var count: Int
        var theta: Bool
    }

    static let color = SimpleMaterial.Color(red: 0x8A / 255, green: 0x8A / 255, blue: 0x8A / 255, alpha: 1)
    let root = Entity()
    let phi = Entity()
    let theta = Entity()
    var shapes: [Shape: NodeShape.Instanced] = [:]

    init() {
        root.addChild(phi)
        root.addChild(theta)
    }

    func hide(_ i: Int, _ n: Pairs.DrawnNode) {
        for onTheta in [false, true] {
            shapes[Shape(count: n.ticks, theta: onTheta)]?.set(i, Ring.bodyInstanceMatrix(n.center, 0), pad: 0)
        }
    }

    func set(_ i: Int, _ n: Pairs.DrawnNode, nodeRadius: Double) {
        for onTheta in [false, true] where n.ticks > 0 && shapes[Shape(count: n.ticks, theta: onTheta)] == nil {
            let ticks = TickMarks.ticks(Vectors.Vec3(0, 0, 0), nodeRadius: nodeRadius, count: n.ticks).filter { $0.theta == onTheta }
            guard let mesh = try? Self.lines(ticks) else {
                continue
            }
            let s = NodeShape.Instanced(mesh: mesh, material: UnlitMaterial(color: Self.color))
            (onTheta ? theta : phi).addChild(s.entity)
            shapes[Shape(count: n.ticks, theta: onTheta)] = s
        }
        for (shape, s) in shapes {
            if shape.count == n.ticks {
                s.put(i, Ring.bodyInstanceMatrix(n.center, 1), pad: nodeRadius)
            } else {
                s.set(i, Ring.bodyInstanceMatrix(n.center, 0), pad: nodeRadius)
            }
        }
    }

    static func lines(_ ticks: [TickMarks.Tick]) throws -> MeshResource {
        let n = ticks.count * 2
        var desc = LowLevelMesh.Descriptor()
        desc.vertexAttributes = [.init(semantic: .position, format: .float3, offset: 0)]
        desc.vertexLayouts = [.init(bufferIndex: 0, bufferStride: MemoryLayout<SIMD3<Float>>.stride)]
        desc.vertexCapacity = n
        desc.indexCapacity = n
        desc.indexType = .uint32
        let mesh = try LowLevelMesh(descriptor: desc)
        var lo = SIMD3<Float>(repeating: .greatestFiniteMagnitude), hi = -lo
        mesh.withUnsafeMutableBytes(bufferIndex: 0) { raw in
            let p = raw.bindMemory(to: SIMD3<Float>.self)
            for (i, t) in ticks.enumerated() {
                p[2 * i] = SIMD3<Float>(t.from)
                p[2 * i + 1] = SIMD3<Float>(t.to)
                lo = min(lo, min(p[2 * i], p[2 * i + 1]))
                hi = max(hi, max(p[2 * i], p[2 * i + 1]))
            }
        }
        mesh.withUnsafeMutableIndices { raw in
            let ix = raw.bindMemory(to: UInt32.self)
            for i in 0..<n {
                ix[i] = UInt32(i)
            }
        }
        mesh.parts.replaceAll([LowLevelMesh.Part(indexCount: n, topology: .line, bounds: BoundingBox(min: lo, max: hi))])
        return try MeshResource(from: mesh)
    }
}
