import Foundation

extension Records {
    func amount(_ t: Int) -> Builder.Amount {
        if self[t, Field.Turn.has] == 0 {
            return Builder.Amount()
        }
        let d = index(t, Field.Turn.d), inc = index(t, Field.Turn.inc)
        return Builder.Amount(d: Axis.Ints(phi: d.phi, theta: d.theta, r: d.r), inc: Axis.Ints(phi: inc.phi, theta: inc.theta, r: inc.r))
    }

    func setAmount(_ t: Int, _ a: Builder.Amount) {
        self[t, Field.Turn.has] = 1
        setIndex(t, Field.Turn.d, Package.Index(phi: a.d.phi, theta: a.d.theta, r: a.d.r))
        setIndex(t, Field.Turn.inc, Package.Index(phi: a.inc.phi, theta: a.inc.theta, r: a.inc.r))
    }

    func head(_ s: Int) -> StepStore.Step {
        let l = index(s, Field.Step.lock), on = index(s, Field.Step.on)
        var h = StepStore.Step()
        h.lockAll = Axis.Ints(phi: l.phi, theta: l.theta, r: l.r)
        h.on = StepStore.LockOn(phi: on.phi == 1, theta: on.theta == 1, r: on.r == 1)
        h.both = self[s, Field.Step.both] == 1
        h.scale = self[s, Field.Step.scale]
        return h
    }

    func setHead(_ s: Int, _ h: StepStore.Step) {
        setIndex(s, Field.Step.lock, Package.Index(phi: h.lockAll.phi, theta: h.lockAll.theta, r: h.lockAll.r))
        setIndex(s, Field.Step.on, Package.Index(phi: h.on.phi ? 1 : 0, theta: h.on.theta ? 1 : 0, r: h.on.r ? 1 : 0))
        self[s, Field.Step.both] = h.both ? 1 : 0
        self[s, Field.Step.scale] = h.playScale
    }
}

extension Builder.Steps {
    func mixed(_ s: Int) -> Bool {
        var ds: Set<Axis.Ints> = []
        r.each(s, .turns) { ds.insert(r.amount($0).d) }
        return ds.count > 1
    }

    func stepHead(_ s: Int) -> String {
        if !r.isLeaf(s) {
            return "its inner steps turn the pairs"
        }
        let n = r[s, Line.turns.count]
        return n == 0 ? "no links in this step" : "turns \(n) pair\(n == 1 ? "" : "s")"
    }
}
