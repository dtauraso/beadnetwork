import SwiftUI

extension Builder.Model {
    public func connect(_ from: String, _ to: String) {
        startPair(from, to)
        Task { await refresh() }
    }

    public func unlink(_ from: String, _ to: String) {
        if let l = link(from, to) {
            removeEdges { $0.from == from && $0.to == to }
            open.remove(l.name)
        }
        stopPair(from, to)
        Task { await refresh() }
    }

    public func setRef(_ id: String, _ k: String, _ sign: Int, typed: Double? = nil) {
        let ref = ref(id)
        let now = k == Axis.theta ? ref.theta : ref.phi
        var v = now + sign * ref.per
        if let typed {
            let n = typed * Double(ref.per)
            if !Builder.whole(n) {
                let shown = Builder.num(Double(now) / Double(ref.per))
                refused = "ref \(id) \(Scenes.goV(typed)): not a whole number of 1/\(ref.per) ticks, so it stays at \(shown)"
                return
            }
            v = Int(n)
        }
        sendRef(id, Links.SetRef(k: k, v: v))
    }
}

struct NetworkCard: View {
    let model: Builder.Model

    var body: some View {
        let sec = model.netPick
        if let pick = model.netChosen(sec) {
            CardGroup {
                switch sec {
                case Builder.netNodes:
                    ref(pick, "φ", Axis.phi, model.ref(pick).ticks.phi)
                    ref(pick, "θ", Axis.theta, model.ref(pick).ticks.theta)
                case Builder.netLinks:
                    if model.nodes.count > 1 {
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(pick)  →")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(width: 56, alignment: .leading).frame(minHeight: Card.touch)
                            FlowChips(chips: chips(pick))
                        }
                        .cardCell()
                    } else {
                        Text("A link needs two nodes.").font(.system(size: 16)).cardCell()
                    }
                case Builder.netMove:
                    if let l = model.links.first(where: { $0.name == pick }) {
                        MoveRow(model: model, link: l)
                    }
                default:
                    Readout(lines: pick == "pairs" ? model.readoutPairs : model.readoutNodes)
                }
            }
        } else {
            Text("No links yet.").font(.system(size: 16)).foregroundStyle(Card.label2).padding(.horizontal, 4)
        }
    }

    func chips(_ from: String) -> [Chip] {
        let others = model.nodes.filter { $0 != from }
        let linked = others.filter { model.link(from, $0) != nil }
        let free = others.filter { model.link(from, $0) == nil }
        return linked.map { to in Chip(label: to, lit: true) { model.unlink(from, to) } }
            + free.map { to in Chip(label: "＋" + to, lit: false) { model.connect(from, to) } }
    }

    func ref(_ id: String, _ label: String, _ k: String, _ v: Double) -> some View {
        HStack {
            Text("node \(id)  ref \(label)").font(.system(size: 16))
            Spacer()
            StepperCell(value: Builder.num(v), down: { model.setRef(id, k, -1) }, up: { model.setRef(id, k, 1) },
                        typed: { model.setRef(id, k, 0, typed: $0) })
        }
        .cardCell()
    }

    static func box<C: View>(_ title: String, _ sub: String, @ViewBuilder _ body: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: title)
            Text(sub)
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .padding(.horizontal, 4)
            CardGroup {
                body()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NetGraph: View {
    let model: Builder.Model
    var lit: (nodes: Set<String>, links: Set<String>) = ([], [])

    static let rad: CGFloat = 13
    static let hot = Color(red: 0.88, green: 0.54, blue: 0.12)
    static let head: CGFloat = 6
    static let turn = 0.45
    static let twin: CGFloat = 3

    var body: some View {
        Canvas { ctx, size in
            let ids = model.nodes
            let pts = ids.map { id -> (Double, Double) in
                let c = model.frame.at(model.polars[id] ?? Links.PolarCounts())
                return (c.x, c.y)
            }
            let at = Self.spots(pts, size)
            for (i, from) in ids.enumerated() {
                for (j, to) in ids.enumerated() where model.link(from, to) != nil {
                    arrow(&ctx, at[i], at[j], model.link(to, from) != nil, lit.links.contains(from + "→" + to))
                }
            }
            for (i, id) in ids.enumerated() {
                let p = at[i]
                let on = lit.nodes.contains(id)
                let box = CGRect(x: p.x - Self.rad, y: p.y - Self.rad, width: 2 * Self.rad, height: 2 * Self.rad)
                ctx.fill(Path(ellipseIn: box), with: .color(on ? Self.hot : .white))
                ctx.stroke(Path(ellipseIn: box), with: .color(.primary))
                ctx.draw(Text(id).font(.system(size: 13, weight: .semibold)).foregroundStyle(on ? .white : .black), at: p)
            }
        }
    }

    static func spots(_ ns: [(Double, Double)], _ size: CGSize) -> [CGPoint] {
        guard let f = ns.first else {
            return []
        }
        var (minX, maxX, minY, maxY) = (f.0, f.0, f.1, f.1)
        for n in ns {
            minX = min(minX, n.0)
            maxX = max(maxX, n.0)
            minY = min(minY, n.1)
            maxY = max(maxY, n.1)
        }
        let m = Double(rad + 6)
        let iw = max(1, size.width - 2 * m), ih = max(1, size.height - 2 * m)
        var s = Double.infinity
        if maxX - minX > 1e-6 {
            s = iw / (maxX - minX)
        }
        if maxY - minY > 1e-6 {
            s = min(s, ih / (maxY - minY))
        }
        if s.isInfinite {
            s = 0
        }
        let cy = (minY + maxY) / 2, my = size.height / 2
        let x0 = (size.width - ((maxX - minX) * s + 2 * m)) / 2
        return ns.map { CGPoint(x: x0 + m + ($0.0 - minX) * s, y: my - ($0.1 - cy) * s) }
    }

    func arrow(_ ctx: inout GraphicsContext, _ p0: CGPoint, _ q0: CGPoint, _ twin: Bool, _ on: Bool) {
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
        ctx.stroke(path, with: .color(on ? Self.hot : .accentColor), lineWidth: on ? 4 : 2)
    }
}
