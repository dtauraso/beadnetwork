import SwiftUI

struct PoleGridCards: View {
    @Binding var state: PoleState
    var k: PoleGrid.Reading

    var body: some View {
        VStack(spacing: 10) {
            PoleCard(title: "nudge crosses", note: abs(k.dqp) == 1 ? "cell" : "cells") {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text((k.dqp < 0 ? "−" : "") + "\(abs(k.dqp))")
                        .font(.system(size: 40, weight: .bold, design: .monospaced))
                        .foregroundStyle(PoleColors.amber)
                    Text("cells").foregroundStyle(PoleColors.muted)
                }
                PoleMeter(fraction: Double(abs(k.dqp)) / 12, color: PoleColors.amber)
            }
            PoleCard(title: "one φ-cell, in world units", note: "r·sinθ·sp") {
                PoleMeter(fraction: k.cellFraction, color: PoleColors.amber)
                HStack(spacing: 14) {
                    Text("θ \(Text(Pole.degrees(state.node.th)).bold().foregroundColor(PoleColors.ink))")
                    Text("Δφ \(Text(Pole.degrees(k.dphi)).bold().foregroundColor(PoleColors.ink))")
                }
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(PoleColors.muted)
            }
            PoleCard(title: "fixed world nudge δ", note: String(format: "%.2f", state.nudge)) {
                Slider(value: $state.nudge, in: 0.01...0.20, step: 0.01)
                Toggle("show input jitter", isOn: $state.jitter)
                    .font(.system(size: 12.5))
                    .foregroundStyle(PoleColors.muted)
            }
            if k.dqp == 0 {
                PoleStatus(ok: true, text: "absorbed — the grid hides the nudge")
            } else {
                PoleStatus(ok: false, text: String(format: "amplified — a %.2f nudge flips the stored cell by %d",
                                                   state.nudge, abs(k.dqp)))
            }
        }
    }
}

struct PoleBearingCards: View {
    @Binding var state: PoleState

    var body: some View {
        let f = PoleBearing.frame(state)
        let ll = state.nudge / (Pole.rWorld * sin(state.target.th)) / Pole.cell
        let gc = state.nudge / Pole.rWorld / Pole.cell
        let safe = f.deg >= PoleBearing.eps
        VStack(spacing: 10) {
            PoleCard(title: "sensitivity per δ nudge", note: "cells") {
                meter("φ / +y", ll, PoleColors.amber)
                meter("great-circle", gc, PoleColors.teal)
            }
            PoleCard(title: "target · stored properties", note: safe ? "frame safe" : "degenerate") {
                PoleRow(key: "r_edge", hint: "‖neighbor − node‖", value: "10.0 wu")
                PoleRow(key: "range c", hint: "∠ ref→target", value: Pole.degrees(f.ang), color: PoleColors.teal)
                PoleRow(key: "bearing ψ", hint: "central azimuth about ref", value: Pole.degrees(f.psi),
                        color: PoleColors.psi)
                PoleRow(key: "gain", hint: "Δstore / Δworld = 1/r_edge", value: "0.100 /wu", color: PoleColors.teal)
                PoleRow(key: "separation from ref", hint: "", value: Pole.degrees(f.deg),
                        color: safe ? PoleColors.ok : PoleColors.danger)
                Toggle("show snapping cells (ref frame)", isOn: $state.showCells)
                    .font(.system(size: 12.5))
                    .foregroundStyle(PoleColors.muted)
            }
            PoleCard {
                VStack(alignment: .leading, spacing: 6) {
                    PoleSwatch(color: PoleColors.teal, text: "c · range arc")
                    PoleSwatch(color: PoleColors.psi, text: "ψ · central azimuth about ref")
                    PoleSwatch(color: PoleColors.muted, text: "ref × target axis", dashed: true)
                    PoleSwatch(color: PoleColors.amberSoft, text: "old +y φ grid")
                }
            }
            if f.fade < 0.5 {
                PoleStatus(ok: false, text: "the frame's one singular point — put ref away from your data")
            } else if ll / gc > 3 {
                PoleStatus(ok: false, text: String(format: "φ grid %.0f× more sensitive — teal unmoved", ll / gc))
            } else {
                PoleStatus(ok: true, text: "both calm here — drag the target to the pole")
            }
        }
    }

    private func meter(_ name: String, _ v: Double, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Text(name).font(.system(size: 12, design: .monospaced)).foregroundStyle(color).frame(width: 96, alignment: .leading)
            PoleMeter(fraction: v / 4, color: color)
            Text(String(format: "%.2f", v)).font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(color).frame(width: 52, alignment: .trailing)
        }
    }
}
