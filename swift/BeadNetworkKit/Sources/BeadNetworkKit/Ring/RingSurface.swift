import Foundation
import simd

public enum Ring {
    public typealias Vec3 = Vectors.Vec3

    public static func torusDefaultAxisAngles() -> (phi: Double, theta: Double) {
        (Double.pi / 2, Double.pi / 2)
    }

    public static func canonicalTorusSurfacePoints(_ a: Double, _ nu: Int, _ nv: Int) -> [Vec3] {
        let rho = 1.0
        var pts: [Vec3] = []
        pts.reserveCapacity(nu * nv)
        for j in 0..<nv {
            let v = Double(j) * (2 * Double.pi / Double(nv))
            let w = rho + a * cos(v)
            let r = (rho * rho + a * a + 2 * rho * a * cos(v)).squareRoot()
            let psi = atan2(a * sin(v), w)
            let cosPsi = cos(psi), sinPsi = sin(psi)
            for i in 0..<nu {
                let u = Double(i) * (2 * Double.pi / Double(nu))
                let sinU = sin(u), cosU = cos(u)
                let phi = atan2((cosPsi * cosPsi * sinU * sinU + sinPsi * sinPsi).squareRoot(), cosPsi * cosU)
                let theta = atan2(sinPsi, cosPsi * sinU)
                pts.append(polar.polar2cart(polar.Polar(r: r, phi: phi, theta: theta)))
            }
        }
        return pts
    }

    static func ringAxisBasis(_ axis: Vec3) -> (Vec3, Vec3, Vec3) {
        let z = Vec3(0, 0, 1)
        let t = axis.normalize()
        let cosA = z.dot(t)
        if cosA > 1 - 1e-9 {
            return (Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(0, 0, 1))
        }
        if cosA < -1 + 1e-9 {
            return (Vec3(1, 0, 0), Vec3(0, -1, 0), Vec3(0, 0, -1))
        }
        let k = z.cross(t).normalize()
        let sinA = (1 - cosA * cosA).squareRoot()
        func rot(_ v: Vec3) -> Vec3 {
            v.scale(cosA).add(k.cross(v).scale(sinA)).add(k.scale(k.dot(v) * (1 - cosA)))
        }
        return (rot(Vec3(1, 0, 0)), rot(Vec3(0, 1, 0)), rot(Vec3(0, 0, 1)))
    }

    public static func ringInstanceMatrix(_ center: Vec3, _ radius: Double, _ axisPhi: Double, _ axisTheta: Double) -> simd_float4x4 {
        let (bx, by, bz) = ringAxisBasis(Camera.anglesToWorldOffset(1, axisPhi, axisTheta))
        func col(_ v: Vec3, _ w: Float) -> SIMD4<Float> { SIMD4(Float(v.x), Float(v.y), Float(v.z), w) }
        return simd_float4x4(col(bx.scale(radius), 0), col(by.scale(radius), 0), col(bz.scale(radius), 0), col(center, 1))
    }

    public static func bodyInstanceMatrix(_ center: Vec3, _ radius: Double) -> simd_float4x4 {
        let r = Float(radius)
        return simd_float4x4(SIMD4(r, 0, 0, 0), SIMD4(0, r, 0, 0), SIMD4(0, 0, r, 0), SIMD4(Float(center.x), Float(center.y), Float(center.z), 1))
    }
}
