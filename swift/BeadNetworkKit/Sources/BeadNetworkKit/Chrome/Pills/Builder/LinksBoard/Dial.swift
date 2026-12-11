import SwiftUI

extension Builder {
    public struct Dial: Sendable, Hashable {
        public var axis: String
        public var start: Double
        public var turn: Double

        public static func of(_ d: Link.Angles) -> Dial {
            if d.phi == 0 && d.theta != 0 {
                return Dial(axis: Axis.theta, start: 0, turn: d.theta)
            }
            return Dial(axis: Axis.phi, start: 0, turn: d.phi)
        }
    }
}

struct DialView: View {
    let dial: Builder.Dial

    nonisolated static let turnTicks = Double(Link.turnTicks)
    nonisolated static let phiInk = Color(red: 1, green: 0x9F / 255.0, blue: 0x1C / 255.0)
    nonisolated static let thetaInk = Color(red: 0x3D / 255.0, green: 0xDC / 255.0, blue: 0x84 / 255.0)
    nonisolated static let guide = Color(red: 0xdd / 255.0, green: 0xe1 / 255.0, blue: 0xe6 / 255.0)
    nonisolated static let tick = Color(red: 0xc8 / 255.0, green: 0xcc / 255.0, blue: 0xd2 / 255.0)
    nonisolated static let startInk = Color(red: 0x9a / 255.0, green: 0xa0 / 255.0, blue: 0xa8 / 255.0)
    nonisolated static let ink = Color(red: 0x22 / 255.0, green: 0x22 / 255.0, blue: 0x22 / 255.0)
    nonisolated static let accent = Color(red: 0x15 / 255.0, green: 0x65 / 255.0, blue: 0xc0 / 255.0)

    var body: some View {
        Canvas { c, size in
            let s = min(size.width, size.height), cx = size.width / 2, cy = size.height / 2, rad = s / 2 - 1.5
            guard rad > 4 else {
                return
            }
            let col = dial.axis == Axis.theta ? Self.thetaInk : Self.phiInk
            func at(_ u: Double, _ rr: Double) -> CGPoint {
                let t = u / Self.turnTicks * 2 * .pi
                return CGPoint(x: cx + rr * sin(t), y: cy - rr * cos(t))
            }
            func disc(_ p: CGPoint, _ rr: Double) -> Path {
                Path(ellipseIn: CGRect(x: p.x - rr, y: p.y - rr, width: 2 * rr, height: 2 * rr))
            }
            func hand(_ u: Double, _ ink: Color, _ w: Double, _ rr: Double, _ cap: CGLineCap) {
                var p = Path()
                p.move(to: CGPoint(x: cx, y: cy))
                p.addLine(to: at(u, rr))
                c.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: w, lineCap: cap))
            }
            let o = CGPoint(x: cx, y: cy)
            c.fill(disc(o, rad), with: .color(.white))
            c.stroke(disc(o, rad), with: .color(Self.guide), lineWidth: 1)
            if s >= 40 {
                for u in 0..<Link.turnTicks {
                    var p = Path()
                    p.move(to: at(Double(u), rad))
                    p.addLine(to: at(Double(u), rad - (u % 3 != 0 ? 3 : 6)))
                    c.stroke(p, with: .color(Self.tick), lineWidth: 1)
                }
            }
            let sw = max(2, s / 14), track = rad - sw, reach = rad - sw * 1.5, knob = s / 16
            let end = dial.start + dial.turn
            if dial.turn != 0 {
                let span = max(-11.999, min(11.999, dial.turn))
                let a0 = dial.start / Self.turnTicks * 2 * .pi - .pi / 2
                var p = Path()
                p.addArc(center: o, radius: track, startAngle: .radians(a0), endAngle: .radians(a0 + span / Self.turnTicks * 2 * .pi), clockwise: span < 0)
                c.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: sw, lineCap: .round, dash: dial.turn < 0 ? [3, 3] : []))
            }
            hand(dial.start, Self.startInk, max(1.2, s / 30), reach, .butt)
            if dial.turn != 0 {
                hand(end, Self.ink, max(1.5, s / 24), reach, .round)
                if s >= 40 {
                    c.fill(disc(at(end, reach), knob), with: .color(Self.accent))
                }
            }
            c.fill(disc(o, max(1.2, s / 28)), with: .color(Self.ink))
        }
    }
}
