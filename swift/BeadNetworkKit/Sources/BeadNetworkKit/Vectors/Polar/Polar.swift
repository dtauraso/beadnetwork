import Foundation

public enum polar {
    public struct Polar: Sendable, Hashable {
        public var r: Double
        public var phi: Double
        public var theta: Double

        public init(r: Double = 0, phi: Double = 0, theta: Double = 0) {
            self.r = r
            self.phi = phi
            self.theta = theta
        }

        public func neg() -> Polar {
            Polar(r: -r, phi: -phi, theta: wrapTurn(-theta))
        }
    }

    public static func compose(_ p: Polar, _ q: Polar) -> Polar {
        Polar(r: p.r + q.r, phi: p.phi + q.phi, theta: wrapTurn(p.theta + q.theta))
    }

    public static func between(_ from: Polar, _ to: Polar) -> Polar {
        Polar(r: to.r - from.r, phi: to.phi - from.phi, theta: wrapTurn(to.theta - from.theta))
    }

    public static func snapDeltaTheta(_ d: Polar) -> Polar {
        Polar(r: d.r, phi: d.phi, theta: wrapTurn((d.theta / .pi).rounded() * .pi))
    }

    static func wrapTurn(_ a: Double) -> Double {
        let twoPi = 2 * Double.pi
        var a = a
        while a > .pi {
            a -= twoPi
        }
        while a <= -.pi {
            a += twoPi
        }
        return a
    }

    public static func polar2cart(_ p: Polar) -> Vectors.Vec3 {
        let st = sin(p.phi)
        return Vectors.Vec3(
            p.r * st * cos(p.theta),
            p.r * cos(p.phi),
            p.r * st * sin(p.theta)
        )
    }

    public static func worldAxisPole() -> (phi: Double, theta: Double) {
        (0, 0)
    }

    static func phiOf(_ v: Vectors.Vec3) -> Double {
        atan2(hypot(v.x, v.z), v.y)
    }

    public static func cart2polar(_ v: Vectors.Vec3) -> Polar {
        Polar(r: v.length(), phi: phiOf(v), theta: atan2(v.z, v.x))
    }

    public static func cart2polarAtTheta(_ v: Vectors.Vec3, _ theta: Double) -> Polar {
        let axial = v.x * cos(theta) + v.z * sin(theta)
        return Polar(r: hypot(axial, v.y), phi: atan2(axial, v.y), theta: theta)
    }
}
