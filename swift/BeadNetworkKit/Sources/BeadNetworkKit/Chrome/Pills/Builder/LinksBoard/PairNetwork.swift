import SwiftUI

extension Builder.Model {
    public func setRef(_ id: String, _ k: String, _ sign: Int, typed: Double? = nil) {
        var ref = place(id).ref
        ref.rescale(sceneS)
        let now = k == Axis.theta ? ref.theta : ref.phi
        var v = now + sign * ref.per
        if let typed {
            let n = typed * Double(ref.per)
            if !Builder.whole(n) {
                let shown = Builder.num(Double(now) / Double(ref.per))
                steps.refused = "ref \(id) \(Scenes.goV(typed)): not a whole number of 1/\(ref.per) ticks, so it stays at \(shown)"
                return
            }
            v = Int(n)
        }
        sendRef(id, Links.SetRef(k: k, v: v, s: ref.s))
    }
}

struct PairNetwork: View {
    let model: Builder.Model
    let link: Int

    static let col: CGFloat = 54

    var body: some View {
        let ref = model.r.ref(link)
        VStack(spacing: 8) {
            now(ref)
            turned(ref.from)
            if model.scene.top != Records.root {
                move(ref)
            }
        }
    }

    func now(_ ref: Package.LinkRef) -> some View {
        let d = model.r.link(link).dir(), a = model.place(ref.from).polar, b = model.place(ref.to).polar
        return box {
            HStack(spacing: 0) {
                Text("where it is now")
                Spacer(minLength: 0)
                ForEach(Builder.axes, id: \.k) { Text($0.label).frame(width: Self.col, alignment: .trailing) }
            }
            .font(.system(size: 13))
            .foregroundStyle(Card.label2)
            row(ref.from + " → " + ref.to, d.phi, d.theta, d.r)
            row("node " + ref.from, a.phi, a.theta, a.r)
            row("node " + ref.to, b.phi, b.theta, b.r)
        }
    }

    func row(_ name: String, _ phi: Double, _ theta: Double, _ r: Double) -> some View {
        HStack(spacing: 0) {
            Text(name)
            Spacer(minLength: 0)
            ForEach(Array([phi, theta, r].enumerated()), id: \.offset) { _, v in
                Text(Builder.num(v)).monospacedDigit().frame(width: Self.col, alignment: .trailing)
            }
        }
        .font(.system(size: 15))
        .frame(minHeight: 28)
    }

    func turned(_ id: String) -> some View {
        let t = model.place(id).ref.ticks
        return box {
            Text("node \(id)'s ref · turns every link out of \(id)")
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
            stepper(id, "φ", Axis.phi, t.phi)
            stepper(id, "θ", Axis.theta, t.theta)
        }
    }

    func stepper(_ id: String, _ label: String, _ k: String, _ v: Double) -> some View {
        HStack {
            Text(label).font(.system(size: 16, weight: .semibold))
            Spacer()
            StepperCell(value: Builder.num(v), down: { model.setRef(id, k, -1) }, up: { model.setRef(id, k, 1) },
                        typed: { model.setRef(id, k, 0, typed: $0) })
        }
    }

    func move(_ ref: Package.LinkRef) -> some View {
        let on = model.moving == link
        return box {
            HStack {
                Text(on ? "tap Move here on another top-level step" : "to another network")
                    .font(.system(size: on ? 14 : 15))
                    .foregroundStyle(on ? Card.label2 : Color.primary)
                Spacer()
                Button(on ? "Cancel" : "Move \(ref.from) → \(ref.to)") { model.moving = on ? 0 : link }
                    .buttonStyle(CardPill(lit: on))
            }
        }
    }

    func box<C: View>(@ViewBuilder _ body: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) { body() }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Board.white, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Board.guide))
    }
}
