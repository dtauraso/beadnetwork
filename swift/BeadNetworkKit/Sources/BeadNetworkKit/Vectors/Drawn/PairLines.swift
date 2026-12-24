import RealityKit

@MainActor
final class ArrowEntities {
    let root = Entity()
    let shaftMesh = MeshResource.generateCylinder(height: 1, radius: 1)
    let headMesh = MeshResource.generateCone(height: 1, radius: 1)
    let material: UnlitMaterial
    var arrows: [(ModelEntity, ModelEntity)] = []
    var shown: [TiltVectors.TiltArrow] = []

    init(color: SimpleMaterial.Color) {
        material = UnlitMaterial(color: color)
    }

    func show(_ list: [TiltVectors.TiltArrow]) {
        while arrows.count < list.count {
            let shaft = ModelEntity(mesh: shaftMesh, materials: [material])
            let head = ModelEntity(mesh: headMesh, materials: [material])
            root.addChild(shaft)
            root.addChild(head)
            arrows.append((shaft, head))
        }
        for (i, (shaft, head)) in arrows.enumerated() {
            let now = i < list.count ? list[i] : nil
            if now == (i < shown.count ? shown[i] : nil) {
                continue
            }
            shaft.isEnabled = now != nil
            head.isEnabled = now != nil
            if let now {
                shaft.transform = Transform(matrix: Self.matrix(now.shaft))
                head.transform = Transform(matrix: Self.matrix(now.head))
            }
        }
        shown = list
    }

    static func matrix(_ m: [Float]) -> simd_float4x4 {
        simd_float4x4(
            SIMD4(m[0], m[1], m[2], m[3]),
            SIMD4(m[4], m[5], m[6], m[7]),
            SIMD4(m[8], m[9], m[10], m[11]),
            SIMD4(m[12], m[13], m[14], m[15])
        )
    }
}

extension Pairs.Drawn {
    func tiltArrows(_ kind: Pairs.ArrowKind, size: Double, where keep: (Pairs.Arrow) -> Bool = { _ in true }) -> [TiltVectors.TiltArrow] {
        arrows.filter { $0.kind == kind && keep($0) }.compactMap { TiltVectors.arrowBetween($0.from, $0.to, size, kind) }
    }
}

extension ArrowEntities {
    static let startVector = SimpleMaterial.Color(red: 0x9C / 255, green: 0x5C / 255, blue: 0xFF / 255, alpha: 1)
    static let litVector = SimpleMaterial.Color(red: 0xE0 / 255, green: 0x8A / 255, blue: 0x1E / 255, alpha: 1)
    static let refVector = SimpleMaterial.Color(red: 0xFF / 255, green: 0xD2 / 255, blue: 0x3F / 255, alpha: 1)
}
