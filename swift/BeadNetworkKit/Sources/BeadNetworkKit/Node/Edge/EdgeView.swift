import Foundation
import RealityKit

public enum EdgeView {
    public static let lineColor: UInt32 = 0xa7dfe5
    public static let lineRadius = 0.35

    static func matrix(_ s: Vectors.Segment) -> simd_float4x4 {
        let a = SIMD3<Float>(s.start), b = SIMD3<Float>(s.end)
        let d = b - a
        let len = simd_length(d)
        let up = SIMD3<Float>(0, 1, 0)
        let rot = len < 1e-6 ? simd_quatf(angle: 0, axis: up) : simd_quatf(from: up, to: d / len)
        let r = Float(lineRadius)
        let scale = simd_float4x4(diagonal: SIMD4<Float>(r, max(len, 1e-6), r, 1))
        var m = simd_float4x4(rot) * scale
        m.columns.3 = SIMD4<Float>((a + b) / 2, 1)
        return m
    }

    @MainActor
    final class Lines {
        let root = Entity()
        let line: NodeShape.Instanced

        init() {
            line = NodeShape.Instanced(mesh: .generateCylinder(height: 1, radius: 1), material: UnlitMaterial(color: NodeShape.color(lineColor)))
            root.addChild(line.entity)
        }

        func show(_ segments: [Vectors.Segment]) {
            let box = NodeShape.bounds(segments.flatMap { [$0.start, $0.end] }, pad: lineRadius)
            line.show(segments.map(matrix), bounds: box)
        }
    }
}
