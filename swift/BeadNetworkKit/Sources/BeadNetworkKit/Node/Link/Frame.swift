import Foundation

public typealias LinkSpace = Link

public enum Link {
    public typealias Vec3 = Vectors.Vec3
    public typealias PolarCounts = polarindex.PolarCounts

    public static let turnTicks = 12

    public struct Frame: Sendable, Hashable {
        public var rho: Double
        public var cr: Double
        public var tphi: Int
        public var ttheta: Int

        public init(rho: Double = 0, cr: Double = 0, tphi: Int = 0, ttheta: Int = 0) {
            self.rho = rho
            self.cr = cr
            self.tphi = tphi
            self.ttheta = ttheta
        }

        var cellPhi: Double { 2 * .pi / Double(tphi) }
        var cellTheta: Double { 2 * .pi / Double(ttheta) }

        public func at(_ i: PolarCounts) -> Vec3 {
            LinkSpace.cart(i.r * cr, i.phi * cellPhi, i.theta * cellTheta)
        }

        public func indexOf(_ p: Vec3) -> PolarCounts {
            let r = p.length()
            if r < 1e-9 {
                return PolarCounts()
            }
            return PolarCounts(
                phi: acos(max(-1, min(1, p.y / r))) / cellPhi,
                theta: atan2(p.z, p.x) / cellTheta,
                r: r / cr
            )
        }

        public func gridAt(_ p: Vec3) -> PolarCounts {
            var j = indexOf(p)
            if j.theta < -1e-9 {
                j.theta += Double(ttheta)
            } else {
                j.theta = j.theta < 0 || j.theta == 0 ? 0 : j.theta
            }
            return j
        }

        public func gridNear(_ p: Vec3, _ was: PolarCounts) -> PolarCounts {
            let j = gridAt(p)
            let n = p.length()
            if n >= 1e-9 && hypot(p.x, p.z) < 1e-9 * n {
                return PolarCounts(phi: j.phi, theta: was.theta, r: j.r)
            }
            let tt = Double(ttheta)
            func gap(_ a: Double) -> Double {
                let d = fmod(fmod(a - was.theta, tt) + tt, tt)
                return min(d, tt - d)
            }
            let o = PolarCounts(phi: Double(tphi) - j.phi, theta: fmod(j.theta + tt / 2, tt), r: j.r)
            if gap(o.theta) < gap(j.theta) - 1e-9 {
                return o
            }
            return j
        }

        public func vec(_ s: Int, _ t: Angles) -> Vec3 {
            cart(s, t.r, wrap(s, t.phi), wrap(s, t.theta))
        }

        func cart(_ s: Int, _ r: Double, _ phi: Double, _ theta: Double) -> Vec3 {
            func ang(_ x: Double) -> Double { x * 2 * .pi / Double(turnTicks * s) }
            var v = LinkSpace.cart(r * rho, ang(phi), ang(theta))
            if phi > half(s) && abs(phi - theta) < 1e-9 {
                v.z = -v.z
            }
            return v
        }
    }

    static func half(_ s: Int) -> Double { Double(turnTicks * s / 2) }

    public static func cart(_ r: Double, _ phi: Double, _ theta: Double) -> Vec3 {
        Vec3(r * sin(phi) * cos(theta), r * cos(phi), r * sin(phi) * sin(theta))
    }

    public static func wrap(_ s: Int, _ t: Double) -> Double {
        let turn = Double(turnTicks * s)
        return fmod(fmod(t, turn) + turn, turn)
    }
}
