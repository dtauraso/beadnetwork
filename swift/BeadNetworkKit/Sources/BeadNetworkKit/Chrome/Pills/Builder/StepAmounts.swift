import Foundation

extension Builder.Steps {
    func stepPath(_ step: Int) -> [Int] { level + [step] }

    public func isParent(_ p: [Int]) -> Bool { doc.step(full(p))?.steps.isEmpty == false }

    public func stepIsParent(_ step: Int) -> Bool { isParent(stepPath(step)) }

    func amountAt(_ p: [Int], _ e: StepStore.Edge) -> Builder.Amount {
        doc.step(full(p))?.amounts[StepStore.name(e)].map(StepStore.amount) ?? Builder.Amount()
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
        edit(full(p)) { s in
            for (e, a) in all {
                s.amounts[StepStore.name(e)] = StepStore.file(e, a)
            }
        }
    }
}
