import SwiftUI

struct PoleState: Sendable, Equatable {
    var az = 0.7
    var el = 0.42
    var node = Pole.Spot(th: 5 * Pole.d2r, ph: 0.6)
    var nudge = 0.05
    var jitter = false
    var showCells = true
    var ref = Pole.Spot(th: 78 * Pole.d2r, ph: -1.9)
    var target = Pole.Spot(th: 9 * Pole.d2r, ph: 0.7)
    var e1 = Pole.V.zero
    var prevU: Pole.V?

    init() {
        settle()
    }

    func rig(_ size: CGSize) -> PoleRig { PoleRig(az: az, el: el, size: size) }

    mutating func orbit(_ dx: Double, _ dy: Double) {
        az += dx * 0.008
        el = Pole.clamp(el - dy * 0.008, -1.35, 1.35)
    }

    mutating func settle() {
        let t = target.v.normalize()
        let u0 = ref.v.normalize()
        let minimum = 15 * Pole.d2r
        let d = Pole.clamp(acos(Pole.clamp(u0.dot(t), -1, 1)), minimum, .pi - minimum)
        var tan = u0.sub(t.scale(u0.dot(t)))
        if tan.length() < 1e-4 {
            tan = t.cross(abs(t.y) < 0.9 ? Pole.V(0, 1, 0) : Pole.V(1, 0, 0))
        }
        tan = tan.normalize()
        ref = Pole.spot(t.scale(cos(d)).add(tan.scale(sin(d))))
        let u = ref.v.normalize()
        if let prev = prevU {
            let ax = prev.cross(u)
            let m = ax.length()
            if m > 1e-6 {
                e1 = Pole.rotate(e1, about: ax.scale(1 / m), by: acos(Pole.clamp(prev.dot(u), -1, 1)))
            }
        } else {
            e1 = abs(u.y) < 0.9 ? Pole.V(0, 1, 0) : Pole.V(1, 0, 0)
        }
        e1 = e1.sub(u.scale(e1.dot(u))).normalize()
        prevU = u
    }
}

enum PoleGrid {
    struct Reading {
        var ph: Double
        var dphi: Double
        var dqp: Int
        var cellFraction: Double
    }

    static func reading(_ s: PoleState, phase: Double) -> Reading {
        let sinTh = sin(s.node.th)
        var ph = s.node.ph
        if s.jitter {
            ph += (0.018 * sin(phase * 1.7) + 0.013 * sin(phase * 0.9)) / (Pole.rWorld * sinTh)
        }
        let dphi = s.nudge / (Pole.rWorld * sinTh)
        let dqp = Pole.round((ph + dphi) / Pole.cell) - Pole.round(ph / Pole.cell)
        return Reading(ph: ph, dphi: dphi, dqp: dqp, cellFraction: Pole.clamp(sinTh, 0, 1))
    }

    static func draw(_ g: inout GraphicsContext, _ r: PoleRig, _ s: PoleState, _ k: Reading) {
        r.ball(&g)
        for d in stride(from: 30.0, through: 150, by: 30) {
            r.path(&g, Pole.parallel(d * Pole.d2r), PoleColors.grid, 1, 0.10)
        }
        for a in stride(from: 0.0, to: 360, by: 15) {
            r.path(&g, Pole.meridian(a * Pole.d2r), PoleColors.amberSoft, 1.1, 0.10)
        }
        r.dot(&g, Pole.sph(0, 0), 4, PoleColors.muted)
        r.label(&g, Pole.sph(0, 0), "+y", PoleColors.muted, 8, -2)
        let cell = (k.ph / Pole.cell).rounded(.down)
        r.path(&g, Pole.meridian(cell * Pole.cell), PoleColors.amber, 2.4, 0.18)
        r.path(&g, Pole.meridian((cell + 1) * Pole.cell), PoleColors.amber, 2.4, 0.18)
        let sweep = (0...40).map { Pole.sph(s.node.th, k.ph - k.dphi + 2 * k.dphi * Double($0) / 40) }
        r.path(&g, sweep, PoleColors.amber, 6, 0.5)
        r.dot(&g, Pole.sph(s.node.th, k.ph), 7, PoleColors.ink, ring: PoleColors.panel)
    }
}
