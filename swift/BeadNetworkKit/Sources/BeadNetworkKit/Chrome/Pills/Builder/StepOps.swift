import Foundation

extension Builder {
    public static let fileStepOpen = "open.bin"

    public enum StepOp: Sendable {
        case add, copy, drop, earlier, later
    }

    public struct Steps: Sendable {
        public var disk: StepStore.Disk
        public var openTop = 0
        public var shown = 0
        public var closed = false
        public var open: [String: Bool] = [:]

        func key(_ step: Int) -> String { "\(disk.level)#\(step)" }
    }
}

extension Scenes {
    public static func writeOpenStep(_ scene: URL, _ path: [Int]) throws {
        try Files.writeAtomic(viewFilePath(scene, fileOpenStep), StepStore.pathKey(path))
    }
}

extension Builder.Model {
    static func loadSteps(_ scene: URL) -> Builder.Steps {
        let root = Scenes.nodesRoot(scene)
        var st = Builder.Steps(disk: StepStore.Disk(root: root))
        st.openTop = Scenes.openTopStep(scene)
        var p = Scenes.openStepPath(scene)
        if st.openTop > 0 {
            if p.count > 1 && p[0] == st.openTop {
                p.removeFirst()
            } else {
                p = Scenes.openStepPath(root)
            }
        }
        if let last = p.last, FileManager.default.fileExists(atPath: root.appending(path: StepStore.levelOf(p)).path) {
            st.disk.level = StepStore.levelOf(Array(p.dropLast()))
            st.shown = last
        }
        return st
    }

    public var stepShown: Int {
        let ns = steps.disk.numbers
        if ns.contains(steps.shown) {
            return steps.shown
        }
        return steps.shown > ns[ns.count - 1] ? ns[ns.count - 1] : ns[0]
    }

    public func stepOpen(_ step: Int) -> Bool { steps.open[steps.key(step)] ?? (step == stepShown) }

    func setStepOpen(_ step: Int, _ on: Bool) {
        steps.open[steps.key(step)] = on
        guard let lvl = steps.disk.lvl, step > 0 else { return }
        do {
            try Scalar.write(StepStore.stepDir(lvl, step).appending(path: Builder.fileStepOpen), on ? 1 : 0)
        } catch {
            refused = "step \(step) open: \(error)"
        }
    }

    func readStepsOpen() {
        guard let lvl = steps.disk.lvl else { return }
        for n in steps.disk.numbers {
            let v = Scalar.load(StepStore.stepDir(lvl, n).appending(path: Builder.fileStepOpen), -1, 0)
            if v >= 0 {
                steps.open[steps.key(n)] = v == 1
            }
        }
    }

    public func rereadSteps() {
        steps.disk.heads = [:]
        steps.disk.readNumbers()
        readStepsOpen()
        for n in steps.disk.numbers {
            _ = steps.disk.stepHead(n)
        }
        readAmounts()
        readTree()
    }

    var innerPath: [Int] {
        var p = StepStore.levelPath(steps.disk.level)
        let n = stepShown
        if n > 0 {
            p.append(n)
        }
        return p
    }

    var openPath: [Int] { steps.openTop > 0 ? [steps.openTop] + innerPath : innerPath }

    func saveOpen() {
        do {
            try Scenes.writeOpenStep(scene.path, openPath)
            if let root = steps.disk.root, root.standardizedFileURL != scene.path.standardizedFileURL {
                try Scenes.writeOpenStep(root, innerPath)
            }
        } catch {
            refused = "open step: \(error)"
        }
    }

    public func showStep(_ n: Int) {
        let was = stepShown
        if steps.open[steps.key(was)] == nil && was > 0 {
            setStepOpen(was, stepOpen(was))
        }
        if n == was && !steps.closed {
            steps.closed = true
            return
        }
        steps.shown = n
        steps.closed = false
        steps.shown = stepShown
        if steps.shown > 0 {
            setStepOpen(steps.shown, true)
        }
        saveOpen()
    }

    public func nameStep(_ n: Int, _ name: String) {
        let r = steps.disk.nameStep(n, name)
        if !r.isEmpty {
            refused = r
        }
    }

    public func stepDirOp(_ op: Builder.StepOp, _ n: Int) {
        let r: String
        do {
            r = try stepDirOpThrows(op, n)
        } catch {
            r = "step \(n): \(error)"
        }
        if !r.isEmpty {
            refused = r
        }
        saveOpen()
    }

    func stepDirOpThrows(_ op: Builder.StepOp, _ n: Int) throws -> String {
        guard let lvl = steps.disk.lvl else {
            return "steps are kept in the scene's steps/ folder, and this scene has none, so nothing changed"
        }
        try steps.disk.writeHeads()
        let ns = StepStore.readStepNumbers(lvl)
        guard ns.contains(n) else {
            return "step \(n): there is no steps/\(n) folder, so nothing changed"
        }
        let fm = FileManager.default
        switch op {
        case .earlier, .later:
            let by = op == .earlier ? -1 : 1
            let i = ns.firstIndex(of: n)! + by
            if i < 0 || i >= ns.count {
                return "step \(n) is already the \(by < 0 ? "first" : "last") step, so it stays"
            }
            return try moveStep(ns, from: n, to: ns[i])
        case .add:
            try steps.disk.shiftSteps(ns, after: n, by: 1)
            try fm.createDirectory(at: StepStore.stepDir(lvl, n + 1), withIntermediateDirectories: true)
            steps.shown = n + 1
            setStepOpen(n + 1, true)
        case .copy:
            try steps.disk.shiftSteps(ns, after: n, by: 1)
            try fm.copyItem(at: StepStore.stepDir(lvl, n), to: StepStore.stepDir(lvl, n + 1))
            steps.shown = n + 1
            setStepOpen(n + 1, true)
        case .drop:
            if ns.count == 1 {
                return "step \(n) is the only step, so it stays"
            }
            try fm.removeItem(at: StepStore.stepDir(lvl, n))
            try steps.disk.shiftSteps(ns, after: n, by: -1)
            steps.shown = n
        }
        rereadSteps()
        return ""
    }

    func moveStep(_ ns: [Int], from: Int, to: Int) throws -> String {
        let refused = try steps.disk.moveDir(ns, from: from, to: to)
        if !refused.isEmpty {
            return refused
        }
        steps.shown = to
        steps.closed = false
        rereadSteps()
        return ""
    }
}
