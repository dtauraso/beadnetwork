import Foundation

extension Builder.Model {
    public func treeStepOp(_ op: Builder.TreeOp, _ p: [Int]) {
        stopPlay()
        if p.isEmpty {
            return
        }
        if steps.openTop > 0 && p.count == 1 && op != .inner {
            topStepOp(op, p[0])
            return
        }
        if crosses(p) {
            refused = "step \(StepStore.pathKey(p)) is inside top step \(p[0]); open that one first"
            return
        }
        do {
            switch op {
            case .inner:
                treeGo(try addInner(p))
            case .drop where try dropLevel(p):
                break
            default:
                treeGo(p)
                let dirOp: [Builder.TreeOp: Builder.StepOp] = [.add: .add, .copy: .copy, .drop: .drop, .earlier: .earlier, .later: .later]
                if let d = dirOp[op] {
                    stepDirOp(d, p[p.count - 1])
                }
            }
        } catch {
            refused = "step \(StepStore.pathKey(p)): \(error)"
        }
        saveOpen()
    }

    func topStepOp(_ op: Builder.TreeOp, _ k: Int) {
        guard reload != nil else {
            refused = "this scene cannot change its top steps: it was opened with no tree root to reload from"
            return
        }
        let tops = Scenes.topSteps(scene.path)
        var open = steps.openTop
        let j = k + (op == .earlier ? -1 : op == .later ? 1 : 0)
        if j < 1 || j > tops.count {
            refused = "step \(k) is already the \(j < 1 ? "first" : "last") step, so it stays"
            return
        }
        if op == .drop && tops.count < 2 {
            refused = "step \(k) is the only step, so it stays"
            return
        }
        writeHeads()
        do {
            switch op {
            case .add, .copy:
                let to = try Scenes.insertTopStep(scene.path, after: k, drop: op == .add ? StepStore.dirSteps : "")
                if open >= to {
                    open += 1
                }
            case .drop:
                try Scenes.removeTopStep(scene.path, k)
                if k == open {
                    openTop([max(1, open - 1)])
                    return
                }
                if k < open {
                    open -= 1
                }
            case .earlier, .later:
                try Scenes.swapTopSteps(scene.path, k, j)
                if open == k {
                    open = j
                } else if open == j {
                    open = k
                }
            case .inner:
                break
            }
        } catch {
            refused = "could not change step \(k): \(error)"
            return
        }
        if open == steps.openTop {
            readTree()
            return
        }
        var p = openPath
        p[0] = open
        openTop(p)
    }
}
