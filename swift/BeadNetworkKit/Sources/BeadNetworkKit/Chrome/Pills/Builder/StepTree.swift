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
            tree = StepStore.tree(doc, ViewState.flags(scene.path, Builder.keyTreeOpen), here: here)
        } else {
            tree = StepStore.findTree(doc, treeFind, here: here)
        }
    }

    public func pathName(_ p: [Int]) -> String { doc.step(p)?.file.name ?? "" }

    public func namePath(_ p: [Int], _ name: String) {
        guard let last = p.last else { return }
        let name = Self.cleanName(name, last)
        scene.live.edit { $0.edit(p) { $0.file.name = name } }
        readTree()
    }

    public func toggleTreeFold(_ p: [Int]) {
        stopPlay()
        if let r = tree.first(where: { $0.path == p }) {
            ViewState.setFlag(scene.path, Builder.keyTreeOpen, StepStore.pathKey(p), !r.open)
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
        var inner = steps.openTop > 0 ? Array(p.dropFirst()) : p
        if inner.isEmpty {
            inner = Scenes.openStepPath(scene.path, top: steps.openTop)
        }
        if inner.isEmpty || doc.step(full(inner)) == nil {
            inner = [1]
        }
        steps.level = Array(inner.dropLast())
        steps.shown = inner[inner.count - 1]
        steps.closed = false
        rereadSteps()
    }

    func crossTo(_ p: [Int]) {
        guard reload != nil else {
            refused = "this scene cannot open another top step: it was opened with no tree root to reload from"
            return
        }
        openTop(p)
    }

    func openTop(_ p: [Int]) {
        var p = p
        if p.count == 1 {
            p += Scenes.openStepPath(scene.path, top: p[0])
        }
        Scenes.writeOpenStep(scene.path, p)
        reload?()
    }

    func addInner(_ p: [Int]) -> [Int] {
        let n = (doc.numbers(p).last ?? 0) + 1
        ViewState.setFlag(scene.path, Builder.keyTreeOpen, StepStore.pathKey(p), true)
        scene.live.edit { d in
            d.edit(p) { s in
                var c = Package.Step()
                if n == 1 {
                    c.amounts = s.amounts
                    s.amounts = [:]
                }
                s.steps[n] = c
            }
        }
        return p + [n]
    }

    func dropLevel(_ p: [Int]) -> Bool {
        let inner = steps.openTop > 0 && !p.isEmpty ? Array(p.dropFirst()) : p
        let up = Array(p.dropLast())
        if inner.isEmpty || (inner.count == 1 && steps.openTop == 0) || doc.numbers(up).count != 1 {
            return false
        }
        let only = doc.numbers(up)[0]
        scene.live.edit { d in
            d.edit(up) { s in
                s.amounts = s.steps[only]?.amounts ?? [:]
                for (to, n) in s.steps[only]?.nodes ?? [:] {
                    for (from, f) in n.links {
                        s.nodes[to, default: Package.Node()].links[from] = f
                    }
                }
                s.steps = [:]
            }
        }
        if inner.count == 1 {
            steps.level = []
            steps.shown = 1
            steps.closed = false
        } else {
            treeGo(up)
        }
        rereadSteps()
        return true
    }
}
