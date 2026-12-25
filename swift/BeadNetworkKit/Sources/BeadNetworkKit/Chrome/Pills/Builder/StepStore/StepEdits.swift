import Foundation

extension Builder.Steps {
    func stepsTurning(_ ref: Package.LinkRef) -> [StepNode] {
        (naming[ref] ?? []).filter { $0.turns.contains(ref) }
    }

    func index(_ s: StepNode, _ had: Set<Package.LinkRef>, _ now: Set<Package.LinkRef>) {
        for r in had.subtracting(now) {
            naming[r]?.removeAll { $0 === s }
        }
        for r in now.subtracting(had) {
            naming[r, default: []].append(s)
        }
    }

    func indexAll(_ s: StepNode) {
        if s.path.starts(with: base) {
            s.all.forEach { index($0, [], $0.names) }
        }
    }

    func forgetAll(_ s: StepNode) {
        s.all.forEach { index($0, $0.names, []) }
    }

    func edit(_ s: StepNode, _ change: (StepNode) -> Void) {
        let was = s.own, had = s.names, path = s.path
        change(s)
        if path.starts(with: base) {
            index(s, had, s.names)
        }
        write { try Package.save(Package.dir(scene.path, path), was, s.own) }
    }

    func edit(_ p: [Int], _ change: (StepNode) -> Void) {
        if !p.isEmpty {
            edit(make(p), change)
        }
    }

    func make(_ p: [Int]) -> StepNode {
        var at = doc
        for k in p {
            if let s = at.steps[k] {
                at = s
            } else {
                let s = StepNode()
                add(s, at: k, to: at)
                at = s
            }
        }
        return at
    }

    func add(_ s: StepNode, at k: Int, to up: StepNode) {
        up.put(s, at: k)
        indexAll(s)
        shape += 1
        write { try Package.save(Package.dir(scene.path, s.path), nil, s.value) }
    }

    func remove(_ s: StepNode) {
        let was = s.value, path = s.path
        forgetAll(s)
        s.unhook()
        shape += 1
        write { try Package.save(Package.dir(scene.path, path), was, nil) }
    }

    func renumber(_ up: StepNode, _ to: (Int) -> Int?, new: (at: Int, step: Package.Step)?) {
        up.renumber(to).forEach(forgetAll)
        if let new {
            let s = StepNode(new.step)
            up.put(s, at: new.at)
            indexAll(s)
        }
        shape += 1
    }
}
