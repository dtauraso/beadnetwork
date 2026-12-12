import SwiftUI

struct FieldOverlay: View {
    let model: WaveModel

    var body: some View {
        TimelineView(.animation) { _ in
            let t = model.t
            Canvas { ctx, _ in
                draw(&ctx, t)
            }
        }
    }

    private func draw(_ ctx: inout GraphicsContext, _ t: Double) {
        let s = model.sources
        guard s.count == 2 else { return }
        Self.arrow(&ctx, s[0], s[1], .white, gap: 8)
        for (i, p) in s.enumerated() {
            let glow = Gradient(colors: [.white.opacity(0.55), .white.opacity(0)])
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - 16, y: p.y - 16, width: 32, height: 32)),
                     with: .radialGradient(glow, center: p, startRadius: 0, endRadius: 16))
            let dot = Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10))
            ctx.fill(dot, with: .color(.white))
            ctx.stroke(dot, with: .color(WaveColors.background), lineWidth: 1.5)
            ctx.draw(Text(i == 0 ? "A" : "B").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.85)),
                     at: CGPoint(x: p.x + 9, y: p.y - 13), anchor: .bottomLeading)
        }
        _ = radius(&ctx, s[0], t, phi: 0, glow: Color(red: 60 / 255, green: 200 / 255, blue: 1))
        if let end = radius(&ctx, s[1], t, phi: model.phi, glow: Color(red: 1, green: 90 / 255, blue: 200 / 255)) {
            Self.arrow(&ctx, s[0], end, Color(red: 1, green: 0.85, blue: 0.4), gap: 0)
        }
    }

    private func radius(_ ctx: inout GraphicsContext, _ b: CGPoint, _ t: Double, phi: Double, glow: Color) -> CGPoint? {
        let tau = 2 * Double.pi
        let k = model.k
        let inner = ((t - phi).truncatingRemainder(dividingBy: tau) + tau).truncatingRemainder(dividingBy: tau) / k
        let r = inner + 15 * tau / k
        guard r <= t / k else { return nil }
        let ang = -Double.pi / 4
        let end = CGPoint(x: b.x + r * cos(ang), y: b.y + r * sin(ang))
        ctx.drawLayer { layer in
            layer.addFilter(.shadow(color: glow, radius: 4))
            layer.stroke(Path(ellipseIn: CGRect(x: b.x - r, y: b.y - r, width: 2 * r, height: 2 * r)), with: .color(.white), lineWidth: 2.5)
        }
        Self.arrow(&ctx, b, end, .white, gap: 0)
        let off = -14.0
        let mid = CGPoint(x: (b.x + end.x) / 2 + off * sin(ang), y: (b.y + end.y) / 2 - off * cos(ang))
        ctx.fill(Path(CGRect(x: mid.x - 8, y: mid.y - 9, width: 16, height: 18)), with: .color(WaveColors.background.opacity(0.8)))
        ctx.draw(Text("r").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white), at: mid)
        return end
    }

    static func arrow(_ ctx: inout GraphicsContext, _ p: CGPoint, _ q: CGPoint, _ color: Color, gap: Double) {
        let dx = q.x - p.x, dy = q.y - p.y, len = hypot(dx, dy)
        guard len >= 1 else { return }
        let ux = dx / len, uy = dy / len
        let tx = q.x - ux * gap, ty = q.y - uy * gap
        var shaft = Path()
        shaft.move(to: p)
        shaft.addLine(to: CGPoint(x: tx - ux * 6, y: ty - uy * 6))
        ctx.stroke(shaft, with: .color(color), lineWidth: 1.5)
        var head = Path()
        head.move(to: CGPoint(x: tx, y: ty))
        head.addLine(to: CGPoint(x: tx - ux * 10 - uy * 4.5, y: ty - uy * 10 + ux * 4.5))
        head.addLine(to: CGPoint(x: tx - ux * 10 + uy * 4.5, y: ty - uy * 10 - ux * 4.5))
        head.closeSubpath()
        ctx.fill(head, with: .color(color))
    }
}

enum WaveColors {
    static let background = Color(red: 13 / 255, green: 17 / 255, blue: 23 / 255)
    static let panel = Color(red: 22 / 255, green: 27 / 255, blue: 34 / 255)
    static let border = Color(red: 48 / 255, green: 54 / 255, blue: 61 / 255)
    static let button = Color(red: 33 / 255, green: 38 / 255, blue: 45 / 255)
    static let text = Color(red: 201 / 255, green: 209 / 255, blue: 217 / 255)
    static let hint = Color(red: 139 / 255, green: 148 / 255, blue: 158 / 255)
    static let on = Color(red: 31 / 255, green: 111 / 255, blue: 235 / 255)
    static let gold = Color(red: 252 / 255, green: 186 / 255, blue: 40 / 255)
}
