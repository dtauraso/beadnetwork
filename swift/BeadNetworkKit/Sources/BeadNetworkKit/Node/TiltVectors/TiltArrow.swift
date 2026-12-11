import Foundation

public enum TiltVectors {
    public typealias Vec3 = Vectors.Vec3

    static let arrowShaftRadiusFrac = 0.035
    static let arrowHeadLenFrac = 0.22
    static let arrowHeadRadiusFrac = 0.09
    static let startWiden = 1.5

    public struct TiltArrow: Sendable, Hashable {
        public var kind: Pairs.ArrowKind
        public var shaft: [Float]
        public var head: [Float]
    }

    static func axisBasisFrom(_ from: Vec3, _ axis: Vec3) -> (Vec3, Vec3, Vec3) {
        let f = from.normalize()
        let t = axis.normalize()
        let cosA = f.dot(t)
        let x = Vec3(1, 0, 0)
        let y = Vec3(0, 1, 0)
        let z = Vec3(0, 0, 1)
        if cosA > 1 - 1e-9 {
            return (x, y, z)
        }
        if cosA < -1 + 1e-9 {
            let perp = abs(f.x) > 0.9 ? y : x
            let k = f.cross(perp).normalize()
            func flip(_ v: Vec3) -> Vec3 {
                v.scale(-1).add(k.scale(2 * k.dot(v)))
            }
            return (flip(x), flip(y), flip(z))
        }
        let k = f.cross(t).normalize()
        let sinA = (1 - cosA * cosA).squareRoot()
        func rot(_ v: Vec3) -> Vec3 {
            v.scale(cosA).add(k.cross(v).scale(sinA)).add(k.scale(k.dot(v) * (1 - cosA)))
        }
        return (rot(x), rot(y), rot(z))
    }

    static func composeColumnMajor(_ b: (Vec3, Vec3, Vec3), _ center: Vec3, _ sx: Double, _ sy: Double, _ sz: Double) -> [Float] {
        let bx = b.0.scale(sx), by = b.1.scale(sy), bz = b.2.scale(sz)
        return [
            Float(bx.x), Float(bx.y), Float(bx.z), 0,
            Float(by.x), Float(by.y), Float(by.z), 0,
            Float(bz.x), Float(bz.y), Float(bz.z), 0,
            Float(center.x), Float(center.y), Float(center.z), 1,
        ]
    }

    public static func arrowBetween(_ from: Vec3, _ to: Vec3, _ size: Double, _ kind: Pairs.ArrowKind) -> TiltArrow? {
        let d = to.sub(from)
        let length = d.length()
        if length < 1e-9 {
            return nil
        }
        return arrowAlong(from, d.normalize(), length, size, kind)
    }

    static func arrowAlong(_ center: Vec3, _ axis: Vec3, _ length: Double, _ size: Double, _ kind: Pairs.ArrowKind) -> TiltArrow {
        let basis = axisBasisFrom(Vec3(0, 1, 0), axis)
        let widen = kind == .start ? startWiden : 1
        let headLen = min(size * arrowHeadLenFrac, length)
        let shaftLen = length - headLen
        let shaftR = size * arrowShaftRadiusFrac * widen
        let shaft = composeColumnMajor(basis, center.add(axis.scale(shaftLen / 2)), shaftR, shaftLen, shaftR)
        let headR = size * arrowHeadRadiusFrac * widen
        let head = composeColumnMajor(basis, center.add(axis.scale(length - headLen / 2)), headR, headLen, headR)
        return TiltArrow(kind: kind, shaft: shaft, head: head)
    }
}
