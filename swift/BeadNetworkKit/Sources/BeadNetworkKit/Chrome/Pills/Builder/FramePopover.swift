import SwiftUI

extension Builder {
    public static let frameRho = "rho"
    public static let frameTphi = "tphi"
    public static let frameTtheta = "ttheta"
    public static let frameCr = "cr"
    public static let frameS = "s"

    static func whole(_ v: Double) -> Bool { v == v.rounded(.towardZero) && v.isFinite }
}

extension Builder.Model {
    public func select(_ l: Link.Link) {
        send(Links.Envelope(to: l.to, msg: .select(name: l.name)))
    }

    public func setTickMs(_ sign: Int, typed: Double? = nil) {
        var v = tickMs + sign
        if let typed {
            if !Builder.whole(typed) || typed < 1 {
                refused = "Δt \(Scenes.goV(typed)): not a whole number of milliseconds of at least 1, so it stays at \(tickMs)"
                return
            }
            v = Int(typed)
        }
        if v < 1 {
            return
        }
        tickMs = v
        scene.live.edit { $0.scene.tickMs = v }
        send(Links.Envelope(to: Links.all, msg: .setTickMs(v)))
    }

    public func setSceneS(_ v: Double) {
        if !Builder.whole(v) || v < 1 {
            refused = "s \(Scenes.goV(v)): not a whole number of at least 1, so it stays at \(s)"
            return
        }
        s = Int(v)
        saveS()
        for id in nodes {
            scene.mesh.send(from: "", Links.Envelope(to: id, msg: .setS(s)))
        }
        Task { await refresh() }
    }

    public func openFrame(_ on: Bool) {
        framePop = on
        frameDraft = [:]
    }

    public func applyFrame() {
        let edits = frameDraft
        openFrame(false)
        if edits.isEmpty {
            return
        }
        var f = frame
        for k in edits.keys.sorted() {
            let v = edits[k]!
            var ok = v > 0
            switch k {
            case Builder.frameRho:
                f.rho = v
            case Builder.frameCr:
                f.cr = v
            case Builder.frameTphi:
                f.tphi = Int(exactly: v.rounded(.towardZero)) ?? 0
                ok = ok && Builder.whole(v) && v.truncatingRemainder(dividingBy: 2) == 0
            case Builder.frameTtheta:
                f.ttheta = Int(exactly: v.rounded(.towardZero)) ?? 0
                ok = ok && Builder.whole(v) && v.truncatingRemainder(dividingBy: 2) == 0
            default:
                break
            }
            if !ok {
                refused = "\(k) \(Scenes.goV(v)): must be above 0 (and whole and even for T_φ and T_θ, since a half turn is half of them), so the frame stays as it is"
                return
            }
        }
        guard let reload else {
            return
        }
        scene.live.edit { d in
            d.scene.maxIndexPhi = f.tphi
            d.scene.maxIndexTheta = f.ttheta
            d.scene.constantR = f.cr
            d.scene.rho = f.rho
        }
        saveS()
        reload()
    }

    func saveS() {
        guard scene.top > 0 else { return }
        let s = s
        scene.live.edit { $0.edit([scene.top]) { $0.file.s = s } }
    }
}

struct FramePopover: View {
    @Bindable var model: Builder.Model

    var body: some View {
        let f = model.frame
        VStack(alignment: .leading, spacing: 10) {
            Text("SHARED BY EVERY STEP").font(.system(size: Board.smallPx, weight: .semibold)).tracking(0.6).foregroundStyle(Board.mute)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                row("s", "ticks per 1/12 turn · applies now") {
                    box(TypedField(value: String(model.sceneS)) { model.setSceneS($0) }, lit: false)
                }
                drafted("ρ", Builder.frameRho, Builder.num(f.rho), "length of one unit of r")
                drafted("T_φ", Builder.frameTphi, String(f.tphi), "index steps a turn in φ")
                drafted("T_θ", Builder.frameTtheta, String(f.ttheta), "index steps a turn in θ")
                drafted("c_r", Builder.frameCr, Builder.num(f.cr), "one radial index step")
                row("Δt", "ms a human tick lasts · applies now") {
                    StepperCell(value: String(model.tickMs), down: { model.setTickMs(-1) }, up: { model.setTickMs(1) }, typed: { model.setTickMs(0, typed: $0) })
                }
            }
            HStack {
                Spacer()
                Button("Cancel") { model.openFrame(false) }
                    .buttonStyle(BoardChip())
                Button("Apply") { model.applyFrame() }
                    .buttonStyle(BoardChip(pri: true))
                    .disabled(model.frameDraft.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 540)
        .boardPanel()
        .presentationBackground(Board.card)
    }

    func row(_ label: String, _ what: String, @ViewBuilder _ field: () -> some View) -> some View {
        GridRow {
            Text(label).font(.system(size: Board.px, weight: .bold))
            field()
            Text(what).font(.system(size: Board.smallPx)).foregroundStyle(Board.mute)
        }
    }

    func drafted(_ label: String, _ k: String, _ now: String, _ what: String) -> some View {
        let staged = model.frameDraft[k]
        return row(label, staged == nil ? what : "\(what) · was \(now)") {
            box(TypedField(value: staged.map(Builder.num) ?? now) { model.frameDraft[k] = $0 }, lit: staged != nil)
        }
    }

    func box(_ field: some View, lit: Bool) -> some View {
        field
            .frame(width: 100)
            .padding(.horizontal, 6)
            .frame(minHeight: Board.rowH)
            .background(lit ? Board.on : Board.white, in: RoundedRectangle(cornerRadius: Board.radius))
            .overlay(RoundedRectangle(cornerRadius: Board.radius).strokeBorder(lit ? Board.accent : Board.edge))
    }
}
