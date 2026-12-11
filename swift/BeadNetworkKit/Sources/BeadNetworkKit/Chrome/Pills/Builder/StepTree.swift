import Foundation

extension Builder {
    public enum TreeOp: Sendable {
        case add, inner, copy, drop, earlier, later
    }
}

extension Builder.Model {
    public func readTree() {
        let here = openPath
        if treeFind.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            tree = StepStore.readTree(scene.path, here: here)
        } else {
            tree = StepStore.findTree(scene.path, treeFind, here: here)
        }
    }

    public func pathName(_ p: [Int]) -> String {
        Files.read(StepStore.pathDir(scene.path, p).appending(path: StepStore.fileStepName), as: String.self) ?? ""
    }

    public func namePath(_ p: [Int], _ name: String) {
        guard let last = p.last else { return }
        if StepStore.pathDir(scene.path, Array(p.dropLast())).standardizedFileURL == steps.disk.lvl?.standardizedFileURL {
            nameStep(last, name)
            readTree()
            return
        }
        do {
            try Files.writeAtomic(StepStore.pathDir(scene.path, p).appending(path: StepStore.fileStepName), name.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch {
            refused = "step \(StepStore.pathKey(p)): \(error)"
        }
        readTree()
    }

    public func toggleTreeFold(_ p: [Int]) {
        stopPlay()
        if let r = tree.first(where: { $0.path == p }) {
            do {
                try Files.writeAtomic(StepStore.pathDir(scene.path, p).appending(path: StepStore.fileTreeOpen), !r.open)
            } catch {
                refused = "step \(StepStore.pathKey(p)) fold: \(error)"
            }
        }
        readTree()
    }

    func crosses(_ p: [Int]) -> Bool { steps.openTop > 0 && (p.isEmpty || p[0] != steps.openTop) }

    public func treeOpen(_ p: [Int]) {
        stopPlay()
        if p == openPath {
            showStep(stepShown)
            return
        }
        if crosses(p) {
            crossTo(p)
            return
        }
        treeGo(p)
        saveOpen()
    }

    func treeGo(_ p: [Int]) {
        guard let root = steps.disk.root else { return }
        var inner = steps.openTop > 0 ? Array(p.dropFirst()) : p
        if inner.isEmpty {
            inner = Scenes.openStepPath(root)
        }
        if inner.isEmpty || !FileManager.default.fileExists(atPath: root.appending(path: StepStore.levelOf(inner)).path) {
            inner = [1]
        }
        writeHeads()
        steps.disk.level = StepStore.levelOf(Array(inner.dropLast()))
        steps.shown = inner[inner.count - 1]
        steps.closed = false
        rereadSteps()
    }

    func writeHeads() {
        do {
            try steps.disk.writeHeads()
        } catch {
            refused = "step heads: \(error)"
        }
    }

    func crossTo(_ p: [Int]) {
        guard reload != nil else {
            refused = "this scene cannot open another top step: it was opened with no tree root to reload from"
            return
        }
        writeHeads()
        openTop(p)
    }

    func openTop(_ p: [Int]) {
        var p = p
        if p.count == 1 {
            p += Scenes.openStepPath(Scenes.topStepDir(scene.path, p[0]))
        }
        do {
            try Scenes.writeOpenStep(scene.path, p)
        } catch {
            refused = "could not open step \(StepStore.pathKey(p)): \(error)"
            return
        }
        let nodes = Scenes.nodesRoot(scene.path)
        do {
            try Dispatch.writeCounts(scene.path, nodes: Dispatch.largestNodeID(nodes), edges: Dispatch.countEdgeFiles(nodes))
        } catch {
            refused = "could not update the counts: \(error)"
            return
        }
        reload?()
    }

    func addInner(_ p: [Int]) throws -> [Int] {
        try steps.disk.writeHeads()
        let dir = StepStore.pathDir(scene.path, p)
        let n = (StepStore.readStepNumbers(dir).last ?? 0) + 1
        try Files.writeAtomic(dir.appending(path: StepStore.fileTreeOpen), true)
        try FileManager.default.createDirectory(at: StepStore.stepDir(dir, n), withIntermediateDirectories: true)
        if n == 1 {
            try StepStore.moveAmounts(dir, StepStore.stepDir(dir, n))
        }
        return p + [n]
    }

    func dropLevel(_ p: [Int]) throws -> Bool {
        let inner = steps.openTop > 0 && !p.isEmpty ? Array(p.dropFirst()) : p
        let up = Array(p.dropLast())
        let upDir = StepStore.pathDir(scene.path, up)
        if inner.isEmpty || (inner.count == 1 && steps.openTop == 0) || StepStore.readStepNumbers(upDir).count != 1 {
            return false
        }
        if inner.count == 1 {
            try steps.disk.writeHeads()
            steps.disk.level = ""
            steps.shown = 1
            steps.closed = false
        } else {
            treeGo(up)
        }
        let only = StepStore.readStepNumbers(upDir)[0]
        try StepStore.moveAmounts(StepStore.stepDir(upDir, only), upDir)
        try FileManager.default.removeItem(at: StepStore.stepsDir(upDir))
        rereadSteps()
        return true
    }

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
