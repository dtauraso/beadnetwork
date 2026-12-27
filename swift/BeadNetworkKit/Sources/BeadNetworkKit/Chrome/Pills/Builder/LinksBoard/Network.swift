import SwiftUI

struct NetGraph: View {
    let model: Builder.Model
    var paint: [Int: Builder.Paint] = [:]
    var turns: [Int: String] = [:]
    var painted = false

    static let rad: CGFloat = 13
    static let head: CGFloat = 6
    static let turn = 0.45
    static let twin: CGFloat = 3
    static let most = 10

    static func shows(_ model: Builder.Model) -> Bool {
        model.nodeCount <= most
    }

    var pts: [(Double, Double)] {
        model.nodes.map { id in
            let c = model.frame.at(model.place(id).polar)
            return (c.x, c.y)
        }
    }

    var body: some View {
        Canvas { ctx, size in
            let ids = model.nodes, recs = ids.map(model.node), r = model.r
            let at = Self.spots(pts, size)
            for (i, a) in recs.enumerated() {
                for (j, b) in recs.enumerated() {
                    let l = r.link(from: a, to: b)
                    if has(l) {
                        arrow(&ctx, at[i], at[j], has(r.link(from: b, to: a)), paint[l], turns[l])
                    }
                }
            }
            for (i, id) in ids.enumerated() {
                let p = at[i]
                let box = CGRect(x: p.x - Self.rad, y: p.y - Self.rad, width: 2 * Self.rad, height: 2 * Self.rad)
                ctx.fill(Path(ellipseIn: box), with: .color(.white))
                ctx.stroke(Path(ellipseIn: box), with: .color(.primary))
                ctx.draw(Text(id).font(.system(size: 13, weight: .semibold)).foregroundStyle(.black), at: p)
            }
        }
    }

    func has(_ l: Int) -> Bool { l != 0 && (!painted || paint[l] != nil) }

    func arrow(_ ctx: inout GraphicsContext, _ p0: CGPoint, _ q0: CGPoint, _ twin: Bool, _ pt: Builder.Paint? = nil, _ turn: String? = nil) {
        var p = p0, q = q0
        let dx = q.x - p.x, dy = q.y - p.y
        let d = hypot(dx, dy)
        if d < 2 * Self.rad + Self.head {
            return
        }
        let ux = dx / d, uy = dy / d
        if twin {
            p = CGPoint(x: p.x - uy * Self.twin, y: p.y + ux * Self.twin)
            q = CGPoint(x: q.x - uy * Self.twin, y: q.y + ux * Self.twin)
        }
        let a = CGPoint(x: p.x + ux * Self.rad, y: p.y + uy * Self.rad)
        let b = CGPoint(x: q.x - ux * (Self.rad + 1), y: q.y - uy * (Self.rad + 1))
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        for t in [Self.turn, -Self.turn] {
            let s = sin(t), c = cos(t)
            path.move(to: b)
            path.addLine(to: CGPoint(x: b.x - (ux * c - uy * s) * Self.head, y: b.y - (ux * s + uy * c) * Self.head))
        }
        let c = pt.map { $0.full ? $0.colour : $0.colour.opacity(0.35) } ?? .accentColor
        ctx.stroke(path, with: .color(c), lineWidth: pt?.full == true ? 4 : 2)
        if let turn, let pt {
            ctx.draw(Text(turn).font(.system(size: 12, weight: .bold)).foregroundStyle(pt.colour), at: CGPoint(x: (a.x + b.x) / 2 + uy * 16, y: (a.y + b.y) / 2 - ux * 16))
        }
    }
}
