import Foundation

extension Builder {
    static let keyStepOpen = "stepOpen"
    static let keyTreeOpen = "treeOpen"

    public enum StepOp: Sendable {
        case add, copy, drop, earlier, later
    }

    public struct Steps: Sendable {
        public var level: [Int] = []
        public var openTop = 0
        public var shown = 0
        public var closed = false
        public var open: [String: Bool] = [:]

        var base: [Int] { openTop > 0 ? [openTop] : [] }

        func key(_ step: Int) -> String { StepStore.pathKey(base + level + [step]) }
    }
}

extension Builder.Model {
    static func loadSteps(_ scene: Startup.Scene) -> Builder.Steps {
        var st = Builder.Steps()
        st.openTop = scene.top
        var p = Scenes.openStepPath(scene.path)
        if st.openTop > 0 {
            if p.count > 1 && p[0] == st.openTop {
                p.removeFirst()
            } else {
                p = Scenes.openStepPath(scene.path, top: st.openTop)
            }
        }
        if let last = p.last, scene.steps.step(st.base + p) != nil {
            st.level = Array(p.dropLast())
            st.shown = last
        }
        st.open = ViewState.flags(scene.path, Builder.keyStepOpen)
        return st
    }

    func full(_ inner: [Int]) -> [Int] { steps.base + inner }

    var numbers: [Int] {
        let ns = doc.numbers(full(steps.level))
        return ns.isEmpty ? [1] : ns
    }

    func headOf(_ step: Int) -> StepStore.Step {
        StepStore.Step(doc.step(full(steps.level + [step]))?.file ?? Package.StepFile())
    }

    public var stepShown: Int {
        let ns = numbers
        if ns.contains(steps.shown) {
            return steps.shown
        }
        return steps.shown > ns[ns.count - 1] ? ns[ns.count - 1] : ns[0]
    }

    public func stepOpen(_ step: Int) -> Bool { steps.open[steps.key(step)] ?? (step == stepShown) }

    func setStepOpen(_ step: Int, _ on: Bool) {
        guard step > 0 else { return }
        steps.open[steps.key(step)] = on
        ViewState.setFlag(scene.path, Builder.keyStepOpen, steps.key(step), on)
    }

    public func rereadSteps() {
        readAmounts()
        readTree()
        showLinks()
    }

    func moveSteps(_ level: [Int], from first: Int, _ change: @escaping @MainActor (URL) throws -> Void) {
        let dir = Package.dir(scene.path, level)
        if let reload, holders.values.contains(where: { $0.count > level.count && $0.starts(with: level) && $0[level.count] >= first }) {
            let path = scene.path, open = full(steps.level + [steps.shown]), top = steps.openTop
            reload {
                try change(dir)
                Scenes.writeOpenStep(path, open)
                if top > 0 {
                    Scenes.writeOpenStep(path, Array(open.dropFirst()), top: top)
                }
            }
            return
        }
        write {
            try change(dir)
            doc = try Package.read(scene.path, nodes: false)
        }
    }

    func dropEmpty(_ was: [[Int]]) {
        let empty = was.filter { $0.count > steps.base.count && doc.turns($0).isEmpty && doc.numbers($0).isEmpty }
        for level in Set(empty.map { Array($0.dropLast()) }).sorted(by: { $0.count > $1.count }) {
            let ns = doc.numbers(level)
            var gone = Set(empty.filter { $0.dropLast() == level[...] }.compactMap(\.last))
            if gone.count == ns.count {
                gone.remove(ns[0])
            }
            if gone.isEmpty {
                continue
            }
            stopPlay()
            let drop = gone, left = ns.count - gone.count
            let to: @Sendable (Int) -> Int? = { n in drop.contains(n) ? nil : n - drop.filter { $0 < n }.count }
            var open = innerPath
            let i = level.count - steps.base.count
            if open.count > i && open.prefix(i) == level.suffix(i) {
                open[i] = to(open[i]) ?? min(open[i], left)
                steps.level = Array(open.dropLast())
                steps.shown = open[open.count - 1]
            }
            moveSteps(level, from: drop.min()!) { try Package.renumber($0, to) }
            saveOpen()
        }
    }

    var innerPath: [Int] {
        var p = steps.level
        let n = stepShown
        if n > 0 {
            p.append(n)
        }
        return p
    }

    var openPath: [Int] { full(innerPath) }

    func saveOpen() {
        Scenes.writeOpenStep(scene.path, openPath)
        if steps.openTop > 0 {
            Scenes.writeOpenStep(scene.path, innerPath, top: steps.openTop)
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

    static func cleanName(_ name: String, _ n: Int) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == "step \(n)" ? nil : name
    }

    public func nameStep(_ n: Int, _ name: String) {
        namePath(full(steps.level + [n]), name)
    }

    public func stepDirOp(_ op: Builder.StepOp, _ n: Int) {
        let r = stepOp(op, n)
        if !r.isEmpty {
            refused = r
        }
        saveOpen()
    }

    func stepOp(_ op: Builder.StepOp, _ n: Int) -> String {
        let lv = full(steps.level)
        let ns = doc.numbers(lv)
        guard ns.contains(n) else {
            return "step \(n): there is no step \(n) here, so nothing changed"
        }
        switch op {
        case .earlier, .later:
            let by = op == .earlier ? -1 : 1
            let i = ns.firstIndex(of: n)! + by
            if i < 0 || i >= ns.count {
                return "step \(n) is already the \(by < 0 ? "first" : "last") step, so it stays"
            }
            let to = ns[i]
            steps.shown = to
            steps.closed = false
            moveSteps(lv, from: min(n, to)) { try Package.renumber($0) { $0 == n ? to : $0 == to ? n : $0 } }
        case .add, .copy:
            steps.shown = n + 1
            setStepOpen(n + 1, true)
            let new = op == .copy ? doc.step(lv + [n]) : Package.Step()
            moveSteps(lv, from: n + 1) { dir in
                try Package.renumber(dir) { $0 > n ? $0 + 1 : $0 }
                try Package.save(Package.stepDir(dir, n + 1), nil, new)
            }
        case .drop:
            if ns.count == 1 {
                return "step \(n) is the only step, so it stays"
            }
            steps.shown = n
            moveSteps(lv, from: n) { try Package.renumber($0) { $0 == n ? nil : $0 > n ? $0 - 1 : $0 } }
        }
        rereadSteps()
        return ""
    }
}
