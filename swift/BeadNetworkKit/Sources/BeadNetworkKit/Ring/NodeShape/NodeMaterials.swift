import Foundation
import RealityKit

extension NodeShape {
    public static let roughness: Float = 0.05
    public static let metalness: Float = 0
    public static let clearcoat: Float = 1
    public static let clearcoatRoughness: Float = 0.02
    public static let specular: Float = 1
    public static let opacity: Float = 0.12
    public static let fill: UInt32 = 0xffffff
    public static let stroke: UInt32 = 0x888888

    static func color(_ hex: UInt32) -> SimpleMaterial.Color {
        SimpleMaterial.Color(
            red: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255,
            alpha: 1
        )
    }

    @MainActor
    static func bodyMaterial(_ hex: UInt32 = fill) -> PhysicallyBasedMaterial {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: color(hex))
        m.roughness = .init(floatLiteral: roughness)
        m.metallic = .init(floatLiteral: metalness)
        m.clearcoat = .init(floatLiteral: clearcoat)
        m.clearcoatRoughness = .init(floatLiteral: clearcoatRoughness)
        m.specular = .init(floatLiteral: specular)
        m.blending = .transparent(opacity: .init(floatLiteral: opacity))
        m.writesDepth = false
        return m
    }

    @MainActor
    static func ringMaterial(_ hex: UInt32 = stroke) -> PhysicallyBasedMaterial {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: color(hex))
        m.roughness = .init(floatLiteral: ringRoughness)
        m.metallic = .init(floatLiteral: 0)
        return m
    }
}
