import RealityKit

@MainActor
final class ArrowEntities {
    let root = Entity()
    let shaftMesh = MeshResource.generateCylinder(height: 1, radius: 1)
    let headMesh = MeshResource.generateCone(height: 1, radius: 1)
    let material: UnlitMaterial
    var arrows: [(ModelEntity, ModelEntity)] = []
    var shown: [TiltVectors.TiltArrow?] = []

    init(color: SimpleMaterial.Color) {
        material = UnlitMaterial(color: color)
    }

    func show(_ list: [TiltVectors.TiltArrow?]) {
        for i in 0..<max(arrows.count, list.count) {
            set(i, i < list.count ? list[i] : nil)
        }
    }

    func set(_ i: Int, _ now: TiltVectors.TiltArrow?) {
        while arrows.count <= i {
            let shaft = ModelEntity(mesh: shaftMesh, materials: [material])
            let head = ModelEntity(mesh: headMesh, materials: [material])
            for e in [shaft, head] {
                e.isEnabled = false
                root.addChild(e)
            }
            arrows.append((shaft, head))
            shown.append(nil)
        }
        if shown[i] == now {
            return
        }
        shown[i] = now
        let (shaft, head) = arrows[i]
        shaft.isEnabled = now != nil
        head.isEnabled = now != nil
        if let now {
            shaft.transform = Transform(matrix: Self.matrix(now.shaft))
            head.transform = Transform(matrix: Self.matrix(now.head))
        }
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

extension Pairs.Arrow {
    func tilt(_ size: Double) -> TiltVectors.TiltArrow? {
        TiltVectors.arrowBetween(from, to, size, kind)
    }
}

extension ArrowEntities {
    static let startVector = SimpleMaterial.Color(red: 0x9C / 255, green: 0x5C / 255, blue: 0xFF / 255, alpha: 1)
    static let litVector = SimpleMaterial.Color(red: 0xE0 / 255, green: 0x8A / 255, blue: 0x1E / 255, alpha: 1)
    static let refVector = SimpleMaterial.Color(red: 0xFF / 255, green: 0xD2 / 255, blue: 0x3F / 255, alpha: 1)
}
