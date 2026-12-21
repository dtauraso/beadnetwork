import Foundation

extension Builder.Model {
    func stepPath(_ step: Int) -> [Int] { steps.level + [step] }

    public func readAmounts() {
        amts = [:]
        let base = steps.base
        leaves = StepStore.leaves(doc, base).map { Array($0.dropFirst(base.count)) }
        for p in leaves {
            amts[StepStore.pathKey(p)] = StepStore.amounts(doc.step(full(p)))
        }
    }

    public func isParent(_ p: [Int]) -> Bool {
        leaves.contains { $0.count > p.count && Array($0.prefix(p.count)) == p }
    }

    public func stepIsParent(_ step: Int) -> Bool { isParent(stepPath(step)) }

    func amountAt(_ p: [Int], _ e: StepStore.Edge) -> Builder.Amount {
        amts[StepStore.pathKey(p)]?[e] ?? Builder.Amount()
    }

    public func amountOf(_ step: Int, _ l: Link.Link) -> Builder.Amount? {
        let p = stepPath(step)
        if isParent(p) || !controls(step, l) {
            return nil
        }
        return amountAt(p, StepStore.Edge(from: l.from, to: l.to))
    }

    func refuseStep(_ step: Int) -> String {
        "step \(step) holds inner steps, so it holds no amounts of its own; open an inner step to change them"
    }

    func setAmount(_ p: [Int], _ e: StepStore.Edge, _ a: Builder.Amount) {
        setAmounts(p, [(e, a)])
    }

    func setAmounts(_ p: [Int], _ all: [(StepStore.Edge, Builder.Amount)]) {
        let key = StepStore.pathKey(p)
        for (e, a) in all {
            amts[key, default: [:]][e] = a
        }
        if !leaves.contains(p) {
            leaves.append(p)
            leaves.sort { $0.lexicographicallyPrecedes($1) }
        }
        scene.live.edit { d in
            d.edit(full(p)) { s in
                for (e, a) in all {
                    s.amounts[StepStore.name(e)] = StepStore.file(e, a)
                }
            }
        }
    }

    public func removeEdges(_ drop: (StepStore.Edge) -> Bool) {
        for p in leaves {
            let key = StepStore.pathKey(p)
            let gone = (amts[key] ?? [:]).keys.filter(drop)
            if gone.isEmpty {
                continue
            }
            for e in gone {
                amts[key]?[e] = nil
            }
            scene.live.edit { d in
                d.edit(full(p)) { s in
                    for e in gone {
                        s.amounts[StepStore.name(e)] = nil
                    }
                }
            }
        }
    }
}
