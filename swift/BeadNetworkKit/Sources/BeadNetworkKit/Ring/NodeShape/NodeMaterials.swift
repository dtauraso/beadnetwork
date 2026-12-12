import Foundation
import RealityKit
import Metal

extension NodeShape {
    public static let glassShader = "nodeGlass"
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
    static let shaders: MTLLibrary = {
        guard let device = MTLCreateSystemDefaultDevice() else {
            preconditionFailure("NodeShape.shaders: no Metal device, so the node glass cannot draw")
        }
        do {
            return try device.makeDefaultLibrary(bundle: .module)
        } catch {
            preconditionFailure("NodeShape.shaders: the package's Metal library did not load: \(error)")
        }
    }()

    @MainActor
    static func bodyMaterial(_ hex: UInt32 = fill) -> CustomMaterial {
        do {
            var m = try CustomMaterial(surfaceShader: .init(named: glassShader, in: shaders), lightingModel: .unlit)
            m.baseColor = .init(tint: color(hex))
            m.custom.value = glassEmission(hex)
            m.blending = .transparent(opacity: .init(floatLiteral: 1))
            m.writesDepth = false
            return m
        } catch {
            preconditionFailure("NodeShape.bodyMaterial: the \(glassShader) surface shader did not build: \(error)")
        }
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
