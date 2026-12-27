import CoreGraphics
import Metal
import RealityKit

@MainActor
final class ArrowEntities {
    struct Shown: Hashable {
        var arrow: TiltVectors.TiltArrow
        var colour: Int?
    }

    let root = Entity()
    let shaftMesh = MeshResource.generateCylinder(height: 1, radius: 1)
    let headMesh = MeshResource.generateCone(height: 1, radius: 1)
    let color: SimpleMaterial.Color
    let dot: Double?
    var arrows: [(ModelEntity, ModelEntity)] = []
    var shown: [Shown?] = []
    var painted: [Int?] = []

    init(color: SimpleMaterial.Color, dot: Double? = nil) {
        self.color = color
        self.dot = dot
    }

    func show(_ list: [TiltVectors.TiltArrow?]) {
        for i in 0..<max(arrows.count, list.count) {
            set(i, i < list.count ? list[i] : nil)
        }
    }

    func set(_ i: Int, _ arrow: TiltVectors.TiltArrow?, colour: Int? = nil) {
        while arrows.count <= i {
            let plain = UnlitMaterial(color: color)
            let shaft = ModelEntity(mesh: shaftMesh, materials: [plain]), head = ModelEntity(mesh: headMesh, materials: [plain])
            for e in [shaft, head] {
                e.isEnabled = false
                root.addChild(e)
            }
            arrows.append((shaft, head))
            shown.append(nil)
            painted.append(nil)
        }
        let now = arrow.map { Shown(arrow: $0, colour: colour) }
        if shown[i] == now {
            return
        }
        shown[i] = now
        let (shaft, head) = arrows[i]
        shaft.isEnabled = now != nil
        head.isEnabled = now != nil
        if let now {
            let c = now.colour.map { NodeShape.color(Builder.stepHexes[$0]) } ?? color, m = Self.matrix(now.arrow.shaft)
            shaft.transform = Transform(matrix: m)
            head.transform = Transform(matrix: Self.matrix(now.arrow.head))
            if let dot {
                shaft.model?.materials = [Self.dotted(c, Double(simd_length(m.columns.1)) / dot)]
            }
            if painted[i] != now.colour {
                painted[i] = now.colour
                head.model?.materials = [UnlitMaterial(color: c)]
                if dot == nil {
                    shaft.model?.materials = [UnlitMaterial(color: c)]
                }
            }
        }
    }

    static func dotted(_ c: SimpleMaterial.Color, _ dots: Double) -> UnlitMaterial {
        guard let stripes else {
            return UnlitMaterial(color: c)
        }
        let repeats = MTLSamplerDescriptor()
        repeats.sAddressMode = .repeat
        repeats.tAddressMode = .repeat
        var m = UnlitMaterial(color: c)
        m.color = .init(tint: c, texture: .init(stripes, sampler: .init(repeats)))
        m.blending = .transparent(opacity: .init(floatLiteral: 1))
        m.opacityThreshold = 0.5
        m.textureCoordinateTransform = .init(scale: SIMD2(1, Float(max(1, dots.rounded()))))
        return m
    }

    static let stripes: TextureResource? = {
        guard let ctx = CGContext(data: nil, width: 8, height: 32, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 8, width: 8, height: 16))
        return ctx.makeImage().flatMap { try? TextureResource(image: $0, options: .init(semantic: .color, mipmapsMode: .none)) }
    }()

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
    static let refVector = SimpleMaterial.Color(red: 0xFF / 255, green: 0xD2 / 255, blue: 0x3F / 255, alpha: 1)
}
