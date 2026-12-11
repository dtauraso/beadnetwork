import SwiftUI

extension StepStore.Step {
    func way(_ k: String) -> Int { lockAll[k] }

    func isOn(_ k: String) -> Bool {
        switch k {
        case Axis.theta: on.theta
        case Axis.r: on.r
        default: on.phi
        }
    }

    mutating func set(_ k: String, way: Int, on o: Bool) {
        lockAll[k] = way
        switch k {
        case Axis.theta: on.theta = o
        case Axis.r: on.r = o
        default: on.phi = o
        }
    }
}

extension Builder.Model {
    func editHead(_ step: Int, _ change: (inout StepStore.Step) -> Void) {
        var st = steps.disk.stepHead(step)
        change(&st)
        steps.disk.heads[step] = st
        guard let lvl = steps.disk.lvl else { return }
        do {
            try StepStore.writeStep(StepStore.stepDir(lvl, step), st)
        } catch {
            refused = "step \(step) head: \(error)"
        }
    }

    public func lockGlyph(_ step: Int, _ k: String) -> String {
        let st = steps.disk.headOf(step)
        if !st.isOn(k) {
            return "·"
        }
        return st.way(k) < 0 ? "↓" : "↑"
    }

    public func cycleLock(_ step: Int, _ k: String) {
        stopPlay()
        editHead(step) { st in
            if !st.isOn(k) {
                st.set(k, way: 1, on: true)
            } else if st.way(k) > 0 {
                st.set(k, way: -1, on: true)
            } else {
                st.set(k, way: 1, on: false)
            }
            st.both = st.both && !st.isOn(k)
        }
    }

    public func pressAll(_ step: Int, _ k: String, _ sign: Int) {
        stopPlay()
        if stepIsParent(step) {
            refused = refuseStep(step)
            return
        }
        if steps.disk.headOf(step).isOn(k) {
            editHead(step) { $0.lockAll[k] = sign }
        }
        steps.shown = step
        for l in links {
            press(l, k, sign)
        }
    }

    public func scaleBy(_ step: Int, _ sign: Int) {
        editHead(step) { $0.scale = max(1, $0.playScale + sign) }
    }
}

struct StepHead: View {
    let model: Builder.Model
    let step: Int

    var body: some View {
        let st = model.steps.disk.headOf(step)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                stepper("×\(st.playScale)") { model.scaleBy(step, $0) }
                Text("press all \(model.links.count) links:").font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                locks(st)
            }
        }
        .buttonStyle(.plain)
    }

    func locks(_ st: StepStore.Step) -> some View {
        ForEach(Builder.axes, id: \.k) { a in
            stepper(a.label + model.lockGlyph(step, a.k), on: st.isOn(a.k), tap: { model.cycleLock(step, a.k) }) {
                model.pressAll(step, a.k, $0)
            }
        }
    }

    func stepper(_ label: String, on: Bool = false, tap: (() -> Void)? = nil, _ go: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 0) {
            Button("−") { go(-1) }.frame(width: 28, height: 32).contentShape(Rectangle())
            if let tap {
                Button(label, action: tap)
                    .font(.callout.weight(on ? .semibold : .regular))
                    .foregroundStyle(on ? DialView.accent : .primary)
                    .frame(minWidth: 32, minHeight: 32)
                    .background(on ? DialView.accent.opacity(0.15) : Color.clear)
                    .contentShape(Rectangle())
            } else {
                Text(label).font(.callout).frame(minWidth: 24)
            }
            Button("＋") { go(1) }.frame(width: 28, height: 32).contentShape(Rectangle())
        }
        .foregroundStyle(DialView.accent)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.secondary.opacity(0.3)))
    }
}
