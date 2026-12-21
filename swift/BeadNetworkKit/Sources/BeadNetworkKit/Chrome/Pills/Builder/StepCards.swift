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
        var st = headOf(step)
        change(&st)
        scene.live.edit { $0.edit(full(steps.level + [step])) { st.put(&$0.file) } }
    }

    public func lockGlyph(_ step: Int, _ k: String) -> String {
        let st = headOf(step)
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
        if headOf(step).isOn(k) {
            editHead(step) { $0.lockAll[k] = sign }
        }
        steps.shown = step
        steps.closed = false
        var set: [(StepStore.Edge, Builder.Amount)] = []
        var sends: [(String, Axis.Ints)] = []
        for l in pairsAt(step) {
            guard var a = amountOf(step, l) else { continue }
            a.step(k, sign)
            set.append((StepStore.Edge(from: l.from, to: l.to), a))
            let n = sign * a.inc[k]
            if n != 0 {
                var d = Axis.Ints()
                d[k] = n
                sends.append((l.name, d))
            }
        }
        setAmounts(stepPath(step), set)
        for (name, d) in sends {
            pairs[name]?.send(.amount(d))
        }
        requestRefresh()
    }

    public func scaleBy(_ step: Int, _ sign: Int) {
        editHead(step) { $0.scale = max(1, $0.playScale + sign) }
    }
}
