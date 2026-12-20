import Foundation

extension LinkSpace.Frame {
    public struct Fit: Sendable, Hashable {
        public var ref: Links.Ref
        public var r: Int
    }

    public func fit(_ l: LinkSpace.Link, from a: LinkSpace.PolarCounts, to b: LinkSpace.PolarCounts, near: Links.Ref) -> Fit? {
        let s = near.per
        let gap = at(b).sub(at(a))
        let len = gap.length()
        var d = l.delta.drawn().1
        d.r = 1
        let u0 = vec(l.delta.drawn().0, d)
        guard len > 1e-9, u0.length() > 1e-9 else {
            return nil
        }
        let u = u0.scale(1 / u0.length()), w = gap.scale(1 / len)
        let reach = hypot(w.x, w.y)
        guard abs(u.y) <= reach + 1e-9 else {
            return nil
        }
        let alpha = atan2(w.x, w.y)
        let spread = acos(max(-1, min(1, u.y / max(reach, 1e-12))))
        let turn = Double(LinkSpace.turnTicks * s)
        func counts(_ rad: Double) -> Int { Int((LinkSpace.wrap(s, rad / (2 * .pi) * turn)).rounded()) % (LinkSpace.turnTicks * s) }
        let tries = [alpha + spread, alpha - spread].map { phi -> Links.Ref in
            let x = w.x * cos(phi) - w.y * sin(phi)
            let theta = atan2(w.z, x) - atan2(u.z, u.x)
            return Links.Ref(phi: counts(phi), theta: counts(theta), s: s)
        }
        func off(_ r: Links.Ref) -> Int {
            let n = LinkSpace.turnTicks * s
            func g(_ a: Int, _ b: Int) -> Int {
                let d = ((a - b) % n + n) % n
                return min(d, n - d)
            }
            return g(r.phi, near.phi) + g(r.theta, near.theta)
        }
        let best = tries.min { off($0) < off($1) }!
        return Fit(ref: best, r: Int((len / rho * Double(l.delta.per)).rounded()))
    }
}
