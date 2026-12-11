import Foundation
import RealityKit

enum EdgeVectors {
    typealias Vec3 = Vectors.Vec3

    static let lineRadius = 1.5
    static let headRadius = 3.0
    static let headLength = headRadius * 2
    static let zeroEps = 1e-9
    static let color = SimpleMaterial.Color(red: 0xa7 / 255, green: 0xdf / 255, blue: 0xe5 / 255, alpha: 1)

    static func arrow(_ from: Vec3, _ to: Vec3) -> TiltVectors.TiltArrow? {
        let d = to.sub(from)
        let len = d.length()
        guard len > zeroEps else {
            return nil
        }
        let dir = d.scale(1 / len)
        let basis = TiltVectors.axisBasisFrom(Vec3(0, 1, 0), dir)
        let headBase = len - headLength
        let shaft = max(headBase - headLength, 0)
        return TiltVectors.TiltArrow(
            kind: .start,
            shaft: TiltVectors.composeColumnMajor(basis, from.add(dir.scale(headLength + shaft / 2)), lineRadius, shaft, lineRadius),
            head: TiltVectors.composeColumnMajor(basis, from.add(dir.scale(headBase + headLength / 2)), headRadius, headLength, headRadius)
        )
    }
}
