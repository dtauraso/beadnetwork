import Foundation

extension NodeShape {
    static let glassOpacity: Float = 0.52

    static let glassByFill: [UInt32: SIMD3<Float>] = [
        0xe3f2fd: [0.316, 0.3295, 0.341],
        0xfff3e0: [0.3565, 0.3435, 0.316],
        0xe1f5fe: [0.3225, 0.3435, 0.3505],
        0xfce4ec: [0.3455, 0.3205, 0.3295],
        0xe0e0e0: [0.2765, 0.2765, 0.2765],
        0xffffff: [0.330, 0.330, 0.330],
    ]

    static func glassEmission(_ fill: UInt32) -> SIMD4<Float> {
        guard let e = glassByFill[fill] else {
            preconditionFailure("NodeShape.glassEmission: no glass colour for fill \(String(fill, radix: 16))")
        }
        return SIMD4(e, glassOpacity)
    }
}
