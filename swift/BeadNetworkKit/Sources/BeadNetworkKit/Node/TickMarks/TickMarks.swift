import Foundation
import RealityKit
import os

public enum TickMarks {
    public typealias Vec3 = Vectors.Vec3

    static let log = Trace.log("TickMarks")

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
    static let color = SimpleMaterial.Color(red: 0x8A / 255, green: 0x8A / 255, blue: 0x8A / 255, alpha: 1)
    static func marks() -> NodeShape.Instanced {
        NodeShape.Instanced(mesh: .generateSphere(radius: 0), material: UnlitMaterial(color: color))
    }

    let root = Entity()
    let phi = Entity()
    let theta = Entity()
    let onPhi = marks()
    let onTheta = marks()

    init() {
        root.addChild(phi)
        root.addChild(theta)
        phi.addChild(onPhi.entity)
        theta.addChild(onTheta.entity)
    }

    func show(count: Int, nodeRadius: Double) {
        let ticks = TickMarks.ticks(Vectors.Vec3(0, 0, 0), nodeRadius: nodeRadius, count: count)
        do {
            onPhi.entity.model?.mesh = try Self.lines(ticks.filter { !$0.theta })
            onTheta.entity.model?.mesh = try Self.lines(ticks.filter(\.theta))
        } catch {
            TickMarks.log.fault("TickEntities.show: \(count) marks: \(String(describing: error), privacy: .public)")
        }
    }

    func set(_ i: Int, _ center: Vectors.Vec3, nodeRadius: Double, on: Bool = true) {
        for marks in [onPhi, onTheta] {
            marks.put(i, Ring.bodyInstanceMatrix(center, on ? 1 : 0), pad: nodeRadius)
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
