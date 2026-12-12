import SwiftUI

enum Pole {
    typealias V = Vectors.Vec3

    struct Spot: Sendable, Equatable {
        var th: Double
        var ph: Double
        var v: V { Pole.sph(th, ph) }
    }

    static let d2r = Double.pi / 180
    static let r2d = 180 / Double.pi
    static let tau = 2 * Double.pi
    static let rWorld = 10.0
    static let cell = 15 * d2r

    static func clamp(_ v: Double, _ a: Double, _ b: Double) -> Double { min(max(v, a), b) }

    static func round(_ x: Double) -> Int { Int((x + 0.5).rounded(.down)) }

    static func sph(_ th: Double, _ ph: Double) -> V { V(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) }

    static func meridian(_ ph: Double) -> [V] { (0...64).map { sph(Double($0) / 64 * .pi, ph) } }

    static func parallel(_ th: Double) -> [V] { (0...72).map { sph(th, Double($0) / 72 * tau) } }

    static func spot(_ v: V) -> Spot { Spot(th: acos(clamp(v.y, -1, 1)), ph: atan2(v.z, v.x)) }

    static func rotate(_ v: V, about k: V, by a: Double) -> V {
        let c = cos(a), s = sin(a)
        return v.scale(c).add(k.cross(v).scale(s)).add(k.scale(k.dot(v) * (1 - c)))
    }

    static func degrees(_ r: Double) -> String {
        let d = r * r2d
        return (d < 0 ? "−" : "") + String(format: "%.1f°", abs(d))
    }
}

struct PoleRig {
    struct Point {
        var x: Double
        var y: Double
        var d: Double
        var front: Bool { d >= 0 }
        var cg: CGPoint { CGPoint(x: x, y: y) }
    }

    var az: Double
    var el: Double
    var size: CGSize
    var cx: Double { Double(size.width) * 0.5 }
    var cy: Double { Double(size.height) * 0.5 }
    var s: Double { Double(min(size.width, size.height)) * 0.40 }

    func rot(_ p: Pole.V) -> Point {
        let x = p.x * cos(az) + p.z * sin(az)
        let z = -p.x * sin(az) + p.z * cos(az)
        return Point(x: x, y: p.y * cos(el) - z * sin(el), d: p.y * sin(el) + z * cos(el))
    }

    func unrot(_ X: Double, _ Y: Double, _ Z: Double) -> Pole.V {
        let y = Y * cos(el) + Z * sin(el)
        let z1 = -Y * sin(el) + Z * cos(el)
        return Pole.V(X * cos(az) - z1 * sin(az), y, X * sin(az) + z1 * cos(az))
    }

    func scr(_ p: Pole.V) -> Point {
        let c = rot(p)
        return Point(x: cx + c.x * s, y: cy - c.y * s, d: c.d)
    }

    func pick(_ at: CGPoint) -> Pole.Spot {
        var X = (Double(at.x) - cx) / s
        var Y = -(Double(at.y) - cy) / s
        let rho = hypot(X, Y)
        let back = rho > 1
        if back {
            let k = max(0, 2 - rho) / rho
            X *= k
            Y *= k
        }
        let zm = max(0, 1 - X * X - Y * Y).squareRoot()
        let sp = Pole.spot(unrot(X, Y, back ? -zm : zm))
        return Pole.Spot(th: Pole.clamp(sp.th, 0.6 * Pole.d2r, .pi - 0.6 * Pole.d2r), ph: sp.ph)
    }
}

enum PoleColors {
    static let ground = Color(rgb: 0x111319)
    static let panel = Color(rgb: 0x171a21)
    static let ink = Color(rgb: 0xe9e7e0)
    static let muted = Color(rgb: 0x99a0ae)
    static let line = Color(rgb: 0x292d37)
    static let grid = Color(rgb: 0x222631)
    static let amber = Color(rgb: 0xe2924c)
    static let amberSoft = Color(rgb: 0xb9773e)
    static let teal = Color(rgb: 0x4fc4b6)
    static let tealSoft = Color(rgb: 0x2f8478)
    static let danger = Color(rgb: 0xe5695b)
    static let ok = Color(rgb: 0x5ac48a)
    static let psi = Color(rgb: 0xa98be6)
}
