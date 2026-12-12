import SwiftUI

enum PoleBearing {
    struct Frame {
        var u: Pole.V
        var t: Pole.V
        var e1: Pole.V
        var e2: Pole.V
        var ang: Double
        var deg: Double
        var fade: Double
        var psi: Double

        func at(_ c: Double, _ a: Double) -> Pole.V {
            u.scale(cos(c)).add(e1.scale(cos(a)).add(e2.scale(sin(a))).scale(sin(c)))
        }

        func round(_ c: Double) -> [Pole.V] { (0...64).map { at(c, Double($0) / 64 * Pole.tau) } }

        func spoke(_ b: Double) -> [Pole.V] { (0...48).map { at(Double($0) / 48 * .pi, b) } }

        func great(_ v: Pole.V, _ to: Double, _ n: Int) -> [Pole.V] {
            (0...n).map { u.scale(cos(to * Double($0) / Double(n))).add(v.scale(sin(to * Double($0) / Double(n)))) }
        }
    }

    static let eps = 9 * Pole.d2r

    static func frame(_ s: PoleState) -> Frame {
        let u = s.ref.v.normalize(), t = s.target.v.normalize()
        let ang = acos(Pole.clamp(u.dot(t), -1, 1))
        let deg = min(ang, .pi - ang)
        let e2 = u.cross(s.e1)
        return Frame(u: u, t: t, e1: s.e1, e2: e2, ang: ang, deg: deg,
                     fade: Pole.clamp((deg - eps) / (15 * Pole.d2r), 0, 1),
                     psi: atan2(t.dot(e2), t.dot(s.e1)))
    }

    static func draw(_ g: inout GraphicsContext, _ r: PoleRig, _ s: PoleState) {
        let f = frame(s)
        r.ball(&g)
        for a in stride(from: 0.0, to: 360, by: 30) {
            r.path(&g, Pole.meridian(a * Pole.d2r), PoleColors.amberSoft, 1, 0.07)
        }
        for d in stride(from: 30.0, through: 150, by: 30) {
            r.path(&g, Pole.parallel(d * Pole.d2r), PoleColors.grid, 1, 0.07)
        }
        r.dot(&g, Pole.sph(0, 0), 3, PoleColors.muted)
        if s.showCells {
            cells(&g, r, f)
        }
        arc(&g, r, f)
        degenerate(&g, r, f)
        pucks(&g, r, f)
        psi(&g, r, f)
    }

    static func cells(_ g: inout GraphicsContext, _ r: PoleRig, _ f: Frame) {
        let step = 20 * Pole.d2r
        for c in stride(from: step, to: .pi - 1e-3, by: step) {
            r.path(&g, f.round(c), PoleColors.tealSoft, 1, 0.09)
        }
        for b in stride(from: 0, to: Pole.tau - 1e-3, by: step) {
            r.path(&g, f.spoke(b), PoleColors.tealSoft, 1, 0.09)
        }
        let bp = (f.psi.truncatingRemainder(dividingBy: Pole.tau) + Pole.tau).truncatingRemainder(dividingBy: Pole.tau)
        let ci = (f.ang / step).rounded(.down) * step, bi = (bp / step).rounded(.down) * step
        for c in [ci, ci + step] where c > 0 && c < .pi {
            r.path(&g, f.round(c), PoleColors.teal, 1.7, 0.18)
        }
        for b in [bi, bi + step] {
            r.path(&g, f.spoke(b), PoleColors.teal, 1.7, 0.18)
        }
    }

    static func arc(_ g: inout GraphicsContext, _ r: PoleRig, _ f: Frame) {
        let side = f.t.sub(f.u.scale(f.t.dot(f.u)))
        guard f.fade > 0, side.length() > 1e-4 else { return }
        let v = side.normalize()
        r.path(&g, f.great(v, Pole.tau, 96), PoleColors.tealSoft, 1.6, 0.16)
        let arc = f.great(v, f.ang, 48)
        r.path(&g, arc, PoleColors.teal, 4.5, 0.4)
        r.arrowHead(&g, arc[arc.count - 2], arc[arc.count - 1], PoleColors.teal)
        r.label(&g, f.great(v, f.ang / 2, 1)[1], "c", PoleColors.teal, 8, -6)
        var ax = f.u.cross(f.t).normalize()
        if ax.y < 0 {
            ax = ax.scale(-1)
        }
        r.path(&g, [ax.scale(-1), ax], PoleColors.muted, 1.6, 0.3, dashed: true)
        r.dot(&g, ax, 3.5, PoleColors.muted)
        r.dot(&g, ax.scale(-1), 3.5, PoleColors.muted)
        r.label(&g, ax, "axis", PoleColors.muted, 9, -2)
    }

    static func degenerate(_ g: inout GraphicsContext, _ r: PoleRig, _ f: Frame) {
        guard f.fade < 1 else { return }
        let q = r.scr(f.t)
        var c = g
        c.opacity = 1 - f.fade
        c.stroke(Path(ellipseIn: CGRect(x: q.x - 16, y: q.y - 16, width: 32, height: 32)),
                 with: .color(PoleColors.danger), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
    }

    static func pucks(_ g: inout GraphicsContext, _ r: PoleRig, _ f: Frame) {
        r.dot(&g, f.u, 6, PoleColors.teal, ring: PoleColors.panel)
        r.label(&g, f.u, "ref", PoleColors.teal, 9, -2)
        r.dot(&g, f.t, 7, PoleColors.ink, ring: PoleColors.panel)
        r.label(&g, f.t, "target", PoleColors.ink, 9, -2)
        r.path(&g, [.zero, f.t], PoleColors.ink, 1.2, 0.3, dashed: true)
        r.label(&g, f.t.scale(0.52), "r_edge", PoleColors.ink, 8, -2)
    }

    static func psi(_ g: inout GraphicsContext, _ r: PoleRig, _ f: Frame) {
        guard f.fade > 0 else { return }
        let rad = 0.5
        let dir = { (a: Double) in f.e1.scale(cos(a)).add(f.e2.scale(sin(a))) }
        r.path(&g, [.zero, f.e1.scale(rad)], PoleColors.psi, 1.2, 0.3, dashed: true)
        r.path(&g, [.zero, dir(f.psi).scale(rad)], PoleColors.psi, 1.7, 0.35)
        let nw = max(2, Pole.round(abs(f.psi) / (4 * Pole.d2r)))
        let wedge = (0...nw).map { dir(f.psi * Double($0) / Double(nw)).scale(rad * 0.62) }
        r.path(&g, wedge, PoleColors.psi, 2.6, 0.4)
        r.arrowHead(&g, wedge[wedge.count - 2], wedge[wedge.count - 1], PoleColors.psi)
        r.label(&g, dir(f.psi).scale(rad), "ψ", PoleColors.psi, 8, -2)
        let cpsi = 26 * Pole.d2r
        r.path(&g, (0...20).map { f.at(cpsi * Double($0) / 20, 0) }, PoleColors.psi, 1.1, 0.2, dashed: true)
        let n = max(2, Pole.round(abs(f.psi) / (3 * Pole.d2r)))
        r.path(&g, (0...n).map { f.at(cpsi, f.psi * Double($0) / Double(n)) }, PoleColors.psi, 2.4, 0.25)
    }
}
