import CoreGraphics
import Foundation
import RealityKit

public enum SceneEnvironment {
    public static let skyTop: SIMD3<Double> = [0.78, 0.77, 0.74]
    public static let skyBottom: SIMD3<Double> = [1.0, 0.88, 0.75]
    public static let sceneAmbientIntensity: Float = 0.6
    public static let sceneDirIntensity: Float = 0.8
    public static let sceneDirFrom: SIMD3<Float> = [0, 0, 10]
    static let width = 64
    static let height = 32
    static let luxPerUnit: Float = 2000

    static func skyColor(_ y: Double) -> SIMD3<Double> {
        let t = max(0, min(1, (y + 1) / 2))
        return skyTop + (skyBottom - skyTop) * (1 - t)
    }

    public static let background: UInt32 = 0xfafafa
    static let backdropRadius: Float = 15000

    @MainActor
    public static func backdrop() -> ModelEntity {
        var m = UnlitMaterial(applyPostProcessToneMap: false)
        m.color = .init(tint: NodeShape.color(background))
        m.faceCulling = .front
        return ModelEntity(mesh: .generateSphere(radius: backdropRadius), materials: [m])
    }

    static func skyImage() -> CGImage? {
        var px = [UInt8](repeating: 255, count: width * height * 4)
        for row in 0..<height {
            let y = cos(Double.pi * (Double(row) + 0.5) / Double(height))
            let c = skyColor(y)
            for col in 0..<width {
                let i = (row * width + col) * 4
                px[i] = UInt8((c.x * 255).rounded())
                px[i + 1] = UInt8((c.y * 255).rounded())
                px[i + 2] = UInt8((c.z * 255).rounded())
            }
        }
        guard let provider = CGDataProvider(data: Data(px) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }

    @MainActor
    public final class Lights {
        public let root = Entity()
        let ibl = Entity()

        public init() {
            let sun = DirectionalLight()
            sun.light.intensity = sceneDirIntensity * luxPerUnit
            sun.look(at: .zero, from: sceneDirFrom, relativeTo: nil)
            root.addChild(sun)
            root.addChild(ibl)
            if let img = skyImage(), let env = try? EnvironmentResource(equirectangular: img) {
                ibl.components.set(ImageBasedLightComponent(source: .single(env), intensityExponent: log2(sceneAmbientIntensity) + 1))
            }
        }

        public func light(_ e: Entity) {
            e.components.set(ImageBasedLightReceiverComponent(imageBasedLight: ibl))
        }
    }
}
