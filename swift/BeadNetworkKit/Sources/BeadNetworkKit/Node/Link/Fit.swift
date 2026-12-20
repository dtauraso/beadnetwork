import Foundation

extension LinkSpace.Frame {
    public struct Aim: Sendable, Hashable {
        public var phi: Double
        public var theta: Double
        public var r: Double

        public var whole: Bool {
            abs(phi - phi.rounded()) < 1e-6 && abs(theta - theta.rounded()) < 1e-6
        }
    }

    public func aim(from a: LinkSpace.PolarCounts, to b: LinkSpace.PolarCounts, ref: Links.Ref, s: Int) -> Aim? {
        let gap = at(b).sub(at(a))
        let len = gap.length()
        guard len > 1e-9 else {
            return nil
        }
        let t = Links.refTurn(ref)
        let sa = sin(2 * .pi * t.phi), ca = cos(2 * .pi * t.phi)
        let sb = sin(2 * .pi * t.theta), cb = cos(2 * .pi * t.theta)
        let x1 = gap.x * ca - gap.y * sa, y = gap.x * sa + gap.y * ca
        let x = x1 * cb + gap.z * sb, z = -x1 * sb + gap.z * cb
        let turn = Double(LinkSpace.turnTicks * max(1, s))
        let phi = acos(max(-1, min(1, y / len))) / (2 * .pi) * turn
        let theta = hypot(x, z) < 1e-9 * len ? 0 : LinkSpace.wrap(max(1, s), atan2(z, x) / (2 * .pi) * turn)
        return Aim(phi: phi, theta: theta, r: len / rho * Double(max(1, s)))
    }
}
