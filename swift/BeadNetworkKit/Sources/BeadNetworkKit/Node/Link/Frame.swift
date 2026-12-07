import Foundation

public enum Link {
    public typealias Vec3 = Vectors.Vec3
    public typealias Place = polarindex.Place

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

        public func at(_ i: Place) -> Vec3 {
            cart(i.r * cr, i.phi * cellPhi, i.theta * cellTheta)
        }

        public func indexOf(_ p: Vec3) -> Place {
            let r = p.length()
            if r < 1e-9 {
                return Place()
            }
            return Place(
                phi: acos(max(-1, min(1, p.y / r))) / cellPhi,
                theta: atan2(p.z, p.x) / cellTheta,
                r: r / cr
            )
        }

        public func gridAt(_ p: Vec3) -> Place {
            var j = indexOf(p)
            if j.theta < -1e-9 {
                j.theta += Double(ttheta)
            } else {
                j.theta = j.theta < 0 || j.theta == 0 ? 0 : j.theta
            }
            return j
        }
    }

    public static func cart(_ r: Double, _ phi: Double, _ theta: Double) -> Vec3 {
        Vec3(r * sin(phi) * cos(theta), r * cos(phi), r * sin(phi) * sin(theta))
    }

    public static func wrap(_ s: Int, _ t: Double) -> Double {
        let turn = Double(turnTicks * s)
        return fmod(fmod(t, turn) + turn, turn)
    }
}
