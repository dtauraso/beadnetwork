import Foundation

extension Link {
    public struct Turn: Sendable, Hashable {
        public var phi: Double
        public var theta: Double

        public init(phi: Double = 0, theta: Double = 0) {
            self.phi = phi
            self.theta = theta
        }

        public func `in`(_ s: Int) -> Angles {
            let t = Double(turnTicks * s)
            return Angles(phi: phi * t, theta: theta * t)
        }

        public func rotate(_ v: Vec3) -> Vec3 {
            let sb = sin(2 * .pi * theta), cb = cos(2 * .pi * theta)
            let sa = sin(2 * .pi * phi), ca = cos(2 * .pi * phi)
            let x = v.x * cb - v.z * sb, z = v.x * sb + v.z * cb
            return Vec3(x * ca + v.y * sa, v.y * ca - x * sa, z)
        }
    }
}

extension LinkSpace.Frame {
    public func linkVec(_ l: LinkSpace.Link, _ ref: LinkSpace.Turn) -> LinkSpace.Vec3 {
        let (p, d) = l.delta.drawn()
        return ref.rotate(vec(p, d))
    }

    public func refVecs(_ s: Int, _ r: LinkSpace.Turn) -> (phi: LinkSpace.Vec3, theta: LinkSpace.Vec3) {
        (r.rotate(cart(s, 1, 0, 0)), r.rotate(cart(s, 1, LinkSpace.half(s) / 2, 0)))
    }
}
