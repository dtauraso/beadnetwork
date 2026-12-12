import SwiftUI

extension PoleRig {
    func ball(_ g: inout GraphicsContext) {
        var shadow = g
        shadow.opacity = 0.35
        shadow.fill(Path(ellipseIn: CGRect(x: cx - s * 0.82, y: cy + s * 0.82, width: s * 1.64, height: s * 0.32)),
                    with: .color(.black))
        let disc = Path(ellipseIn: CGRect(x: cx - s, y: cy - s, width: 2 * s, height: 2 * s))
        let shade = Gradient(stops: [
            .init(color: Color(rgb: 0x2b313d), location: 0),
            .init(color: Color(rgb: 0x1a1e27), location: 0.55),
            .init(color: Color(rgb: 0x0c0e13), location: 1),
        ])
        g.fill(disc, with: .radialGradient(shade, center: CGPoint(x: cx - s * 0.4, y: cy - s * 0.45),
                                           startRadius: s * 0.1, endRadius: s * 1.5))
        g.stroke(disc, with: .color(Color(red: 120 / 255, green: 130 / 255, blue: 150 / 255).opacity(0.25)), lineWidth: 1)
    }

    func path(_ g: inout GraphicsContext, _ pts: [Pole.V], _ color: Color, _ w: Double, _ back: Double,
              dashed: Bool = false) {
        let sp = pts.map(scr)
        guard sp.count > 1 else { return }
        var run = Path()
        var runFront = (sp[0].d + sp[1].d) >= 0
        func flush(_ g: inout GraphicsContext) {
            var c = g
            c.opacity = runFront ? (dashed ? 0.95 : 1) : back
            let width = runFront || dashed ? w : w * 0.8
            c.stroke(run, with: .color(color), style: StrokeStyle(lineWidth: width, dash: dashed ? [5, 5] : []))
        }
        run.move(to: sp[0].cg)
        for i in 1..<sp.count {
            let front = (sp[i - 1].d + sp[i].d) >= 0
            if front != runFront {
                flush(&g)
                run = Path()
                run.move(to: sp[i - 1].cg)
                runFront = front
            }
            run.addLine(to: sp[i].cg)
        }
        flush(&g)
    }

    @discardableResult
    func dot(_ g: inout GraphicsContext, _ p: Pole.V, _ rad: Double, _ color: Color, ring: Color? = nil) -> Point {
        let q = scr(p)
        var c = g
        c.opacity = q.front ? 1 : 0.32
        let circle = Path(ellipseIn: CGRect(x: q.x - rad, y: q.y - rad, width: 2 * rad, height: 2 * rad))
        c.fill(circle, with: .color(color))
        if let ring {
            c.stroke(circle, with: .color(ring), lineWidth: 2)
        }
        return q
    }

    func arrowHead(_ g: inout GraphicsContext, _ pa: Pole.V, _ pb: Pole.V, _ color: Color) {
        let a = scr(pa), b = scr(pb)
        guard b.front else { return }
        let ang = atan2(b.y - a.y, b.x - a.x), l = 8.5
        var head = Path()
        head.move(to: b.cg)
        head.addLine(to: CGPoint(x: b.x - l * cos(ang - 0.42), y: b.y - l * sin(ang - 0.42)))
        head.addLine(to: CGPoint(x: b.x - l * cos(ang + 0.42), y: b.y - l * sin(ang + 0.42)))
        head.closeSubpath()
        g.fill(head, with: .color(color))
    }

    func label(_ g: inout GraphicsContext, _ p: Pole.V, _ text: String, _ color: Color, _ dx: Double = 8,
               _ dy: Double = 0) {
        let q = scr(p)
        guard q.front else { return }
        g.draw(Text(text).font(.system(size: 12, design: .monospaced)).foregroundColor(color),
               at: CGPoint(x: q.x + dx, y: q.y + dy), anchor: .leading)
    }
}
