import SwiftUI

struct PoleStage: View {
    enum Mode { case node, orbit }

    @Binding var state: PoleState
    var bearing: Bool
    var phase: Double
    @State private var mode: Mode?
    @State private var last = CGPoint.zero

    var body: some View {
        GeometryReader { geo in
            let snap = state
            Canvas { g, size in
                let r = snap.rig(size)
                if bearing {
                    PoleBearing.draw(&g, r, snap)
                } else {
                    PoleGrid.draw(&g, r, snap, PoleGrid.reading(snap, phase: phase))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag($0, geo.size) }
                .onEnded { _ in mode = nil })
        }
        .aspectRatio(1 / 0.875, contentMode: .fit)
        .background(PoleColors.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(alignment: .bottomLeading) {
            Text(bearing ? "drag the target anywhere · ref keeps its distance" : "drag the node · orbit the empty space")
                .font(.system(size: 13))
                .foregroundStyle(PoleColors.muted)
                .padding(10)
        }
    }

    private func drag(_ v: DragGesture.Value, _ size: CGSize) {
        let r = state.rig(size)
        if mode == nil {
            let p = r.scr(bearing ? state.target.v : state.node.v)
            let near = hypot(Double(v.startLocation.x) - p.x, Double(v.startLocation.y) - p.y) < 22
            mode = near ? .node : .orbit
            last = v.startLocation
        }
        if mode == .node {
            let spot = r.pick(v.location)
            if bearing {
                state.target = spot
                state.settle()
            } else {
                state.node = spot
            }
        } else {
            state.orbit(Double(v.location.x - last.x), Double(v.location.y - last.y))
        }
        last = v.location
    }
}

struct PoleExplainer: View {
    @State private var state = PoleState()
    @State private var bearing = false
    let done: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Pole explainer").font(.system(size: Card.title, weight: .bold))
                    Spacer()
                    Button("Done", action: done).buttonStyle(CardPill())
                }
                Text("One coordinate dies at the pole. The other never does.")
                    .font(.system(size: 15))
                    .foregroundStyle(Card.label2)
                Picker("", selection: $bearing) {
                    Text("φ about fixed +y").tag(false)
                    Text("great-circle bearing").tag(true)
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                TimelineView(.animation(paused: bearing || !state.jitter)) { tl in
                    let phase = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000) * 8.4
                    VStack(spacing: 14) {
                        PoleStage(state: $state, bearing: bearing, phase: phase)
                        if bearing {
                            PoleBearingCards(state: $state)
                        } else {
                            PoleGridCards(state: $state, k: PoleGrid.reading(state, phase: phase))
                        }
                    }
                }
                footer
            }
            .padding(16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .cardSurface()
    }

    private var footer: some View {
        let cause = Text("Root cause").bold().foregroundColor(PoleColors.ink)
        let status = Text("Status").bold().foregroundColor(PoleColors.ink)
        return Text("\(cause) — position is stored as φ about the fixed +y pole, then quantized, locked, and persisted; φ is degenerate there so a nudge crosses many grid cells and the lock freezes a wrong one. \(status) — the conversion no longer degrades here: Polar.cart2polar takes θ from atan2(hypot(x, z), y), which reads both legs instead of dividing, so it stays accurate along the pole axis where acos(y/r) returned exactly 0. The grid degeneracy above is a separate thing and is untouched: it is a property of quantizing φ about a fixed pole, where every φ names the same point, not of how the angle is computed.")
            .font(.system(size: 13))
            .foregroundStyle(PoleColors.muted)
    }
}

