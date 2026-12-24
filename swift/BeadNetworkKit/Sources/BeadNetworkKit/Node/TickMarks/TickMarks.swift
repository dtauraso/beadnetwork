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
    var shapes: [Shape: NodeShape.Instanced] = [:]
    var slots: [String: (count: Int, i: Int)] = [:]

    func show(_ nodes: [Pairs.DrawnNode], nodeRadius: Double, flags: OverlayFlags.State) {
        for count in Set(nodes.map(\.ticks)) where count > 0 {
            for theta in [false, true] where shapes[Shape(count: count, theta: theta)] == nil {
                let ticks = TickMarks.ticks(Vectors.Vec3(0, 0, 0), nodeRadius: nodeRadius, count: count).filter { $0.theta == theta }
                guard let mesh = try? Self.lines(ticks) else {
                    continue
                }
                let s = NodeShape.Instanced(mesh: mesh, material: UnlitMaterial(color: Self.color))
                root.addChild(s.entity)
                shapes[Shape(count: count, theta: theta)] = s
            }
        }
        for (shape, s) in shapes {
            let at = flags[shape.theta ? "thetaTicks" : "phiTicks"] ? nodes.filter { $0.ticks == shape.count }.map(\.center) : []
            s.show(at.map(Self.matrix), bounds: NodeShape.bounds(at, pad: nodeRadius))
        }
        slots = [:]
        for same in Dictionary(grouping: nodes, by: \.ticks).values {
            for (i, n) in same.enumerated() {
                slots[n.id] = (n.ticks, i)
            }
        }
    }

    func set(_ n: Pairs.DrawnNode, nodeRadius: Double) -> Bool {
        guard let slot = slots[n.id], slot.count == n.ticks else {
            return false
        }
        for theta in [false, true] {
            shapes[Shape(count: slot.count, theta: theta)]?.set(slot.i, Self.matrix(n.center), pad: nodeRadius)
        }
        return true
    }

    static func matrix(_ at: Vectors.Vec3) -> simd_float4x4 {
        Transform(translation: SIMD3<Float>(at)).matrix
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
