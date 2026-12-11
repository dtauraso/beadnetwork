import SwiftUI

extension Builder.Model {
    public func connect(_ from: String, _ to: String) {
        scene.pairs.connect(from: from, to: to)
        Task { await refresh() }
    }

    public func unlink(_ from: String, _ to: String) {
        if let l = link(from, to) {
            removeEdges { $0.from == from && $0.to == to }
            open.remove(l.name)
        }
        scene.pairs.disconnect(from: from, to: to)
        Task { await refresh() }
    }

    public func setRef(_ id: String, _ k: String, _ sign: Int, typed: Double? = nil) {
        let ref = node(id).ref
        let now = k == Axis.theta ? ref.theta : ref.phi
        var v = now + sign
        if let typed {
            if !Builder.whole(typed) {
                refused = "ref \(id) \(Scenes.goV(typed)): not a whole number, so it stays at \(now)"
                return
            }
            v = Int(exactly: typed) ?? now
        }
        send(Links.Envelope(to: id, msg: .setRef(Links.SetRef(k: k, v: v))))
    }
}

struct NetworkCard: View {
    let model: Builder.Model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !model.nodes.isEmpty {
                Self.box("network", "seen along z · one link into each node") {
                    NetGraph(model: model).frame(height: 150)
                }
                Self.box("nodes", "each node's reference Δφ and Δθ, which turn every link out of it") {
                    ForEach(model.nodes, id: \.self) { id in
                        HStack(spacing: 10) {
                            Text(id).font(.body.weight(.semibold)).frame(width: 40, alignment: .leading)
                            ref(id, "φ", Axis.phi, model.node(id).ref.phi)
                            ref(id, "θ", Axis.theta, model.node(id).ref.theta)
                        }
                    }
                }
            }
            if model.nodes.count > 1 {
                Self.box("links", "each node, then the nodes it feeds · tap one to unlink") {
                    ForEach(model.nodes, id: \.self) { from in
                        HStack(alignment: .top, spacing: 6) {
                            Text("\(from)  →").font(.body.weight(.semibold)).frame(width: 56, alignment: .leading)
                            FlowChips(chips: chips(from))
                        }
                    }
                }
            }
        }
    }

    func chips(_ from: String) -> [Chip] {
        let others = model.nodes.filter { $0 != from }
        let linked = others.filter { model.link(from, $0) != nil }
        let free = others.filter { model.link(from, $0) == nil }
        return linked.map { to in Chip(label: to, lit: true) { model.unlink(from, to) } }
            + free.map { to in Chip(label: "＋" + to, lit: false) { model.connect(from, to) } }
    }

    func ref(_ id: String, _ label: String, _ k: String, _ v: Int) -> some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(.secondary)
            StepperCell(value: String(v), down: { model.setRef(id, k, -1) }, up: { model.setRef(id, k, 1) },
                        typed: { model.setRef(id, k, 0, typed: $0) })
        }
    }

    static func box<C: View>(_ title: String, _ sub: String, @ViewBuilder _ body: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.body.weight(.semibold))
            Text(sub).font(.caption).foregroundStyle(.secondary)
            body()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).stroke(DialView.guide))
    }
}

struct Chip: Identifiable {
    let label: String
    let lit: Bool
    let act: () -> Void
    var id: String { label }
}

struct FlowChips: View {
    let chips: [Chip]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(chips) { c in
                    Button(action: c.act) {
                        Text(c.label)
                            .font(.callout)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .foregroundStyle(c.lit ? Color.white : Color.secondary)
                            .background(Capsule().fill(c.lit ? Color.accentColor : Color.clear))
                            .overlay(Capsule().stroke(c.lit ? Color.accentColor : DialView.guide))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct NetGraph: View {
    let model: Builder.Model

    static let rad: CGFloat = 9
    static let head: CGFloat = 6
    static let turn = 0.45
    static let twin: CGFloat = 3

    var body: some View {
        Canvas { ctx, size in
            let ids = model.nodes
            let pts = ids.map { id -> (Double, Double) in
                let c = model.frame.at(model.places[id] ?? Links.Place())
                return (c.x, c.y)
            }
            let at = Self.spots(pts, size)
            for (i, from) in ids.enumerated() {
                for (j, to) in ids.enumerated() where model.link(from, to) != nil {
                    arrow(&ctx, at[i], at[j], model.link(to, from) != nil)
                }
            }
            for (i, id) in ids.enumerated() {
                let p = at[i]
                let box = CGRect(x: p.x - Self.rad, y: p.y - Self.rad, width: 2 * Self.rad, height: 2 * Self.rad)
                ctx.fill(Path(ellipseIn: box), with: .color(.white))
                ctx.stroke(Path(ellipseIn: box), with: .color(.primary))
                ctx.draw(Text(id).font(.system(size: 10)).foregroundStyle(.black), at: p)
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

    func arrow(_ ctx: inout GraphicsContext, _ p0: CGPoint, _ q0: CGPoint, _ twin: Bool) {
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
        ctx.stroke(path, with: .color(.accentColor), lineWidth: 2)
    }
}
