import Foundation

extension Builder.Steps {
    var linkHolders: [[Int]] {
        let p = openPath
        let b = base.count
        return [base] + (b < p.count ? (b + 1...p.count).map { Array(p.prefix($0)) } : [])
    }

    func stepsTurning(_ ref: Package.LinkRef) -> [[Int]] {
        doc.world(base).filter { doc.turns($0).contains(ref) }
    }
}

extension Builder.Model {
    var links: [Link.Link] {
        let on = steps.linkHolders, turned = steps.doc.turns(steps.openPath)
        return Pairs.sortLinks(all.values.filter { on.contains(steps.holders[$0.name] ?? steps.base) || turned.contains($0.ref) })
    }

    var shownLinks: Set<String> { Set(pairs.keys.filter(shows)) }

    func shows(_ name: String) -> Bool {
        pairs[name] != nil && (steps.linkHolders.contains(steps.holders[name] ?? steps.base) || steps.doc.turns(steps.openPath).contains { $0.name == name })
    }

    func followers(_ ref: Package.LinkRef) -> [Package.LinkRef] { all[ref.name]?.followers ?? [] }

    func chain(after ref: Package.LinkRef) -> [Package.LinkRef] {
        var out: [Package.LinkRef] = [], todo = [ref]
        while let r = todo.popLast() {
            let new = followers(r).filter { $0 != ref && !out.contains($0) }
            out += new
            todo += new
        }
        return out
    }

    func setFollowers(_ ref: Package.LinkRef, _ f: [Package.LinkRef]) {
        let was = followers(ref)
        if was != f {
            all[ref.name]?.followers = f
            for l in was where all[l.name]?.before == ref {
                all[l.name]?.before = nil
            }
            for l in f {
                all[l.name]?.before = ref
            }
            pairs[ref.name]?.send(.followers(f))
        }
    }

    func unhook(_ ref: Package.LinkRef) {
        if let up = all[ref.name]?.before {
            setFollowers(up, followers(up).filter { $0 != ref })
        }
    }

    static let nodeCap = 10

    func overCap(_ ref: Package.LinkRef, in step: [Int]) -> Bool {
        let count = Set((steps.doc.turns(step) + [ref]).flatMap { [$0.from, $0.to] }).count
        if count > Self.nodeCap {
            steps.refused = "\(ref.name): \(steps.pathLabel(step)) would have \(count) nodes, and a step holds at most \(Self.nodeCap)"
            return true
        }
        return false
    }

    func refuses(_ ref: Package.LinkRef, after ups: [Package.LinkRef], in step: [Int]) -> Bool {
        if steps.doc.turns(step).contains(where: { $0.to == ref.from || $0.from == ref.to }) {
            return true
        }
        let reverse = Package.LinkRef(from: ref.to, to: ref.from)
        return ups.contains { up in
            var at: Package.LinkRef? = up, seen: Set<Package.LinkRef> = []
            while let l = at, seen.insert(l).inserted {
                if l == reverse {
                    return true
                }
                at = all[l.name]?.before
            }
            return false
        }
    }

    func addLink(_ l: Link.Link) {
        all[l.name] = l
        steps.holders[l.name] = steps.base
        startPair(l)
        if let p = pairs[l.name] {
            p.send(.followers(l.followers))
        } else {
            steps.write { try Package.put(Package.linkFile(Package.dir(scene.path, steps.base), l.from, l.to), l.file) }
        }
    }

    func link(_ l: Link.Link, after up: Package.LinkRef?, in step: [Int]) {
        let ref = l.ref, level = Array(step.dropLast()), doc = steps.doc
        if all[l.name] == nil {
            addLink(l)
        }
        if !doc.turns(step).contains(ref) {
            let at = doc.numbers(level).map { level + [$0] }.first { doc.turns($0).contains(ref) }
            steps.changeSteps { d in
                if let at {
                    d.move(ref, from: at, to: step)
                } else {
                    d.turn(ref, in: step)
                }
            }
        }
        unhook(ref)
        if let up {
            setFollowers(up, followers(up) + [ref])
        }
        let next = steps.doc.turns(steps.doc.step(step, by: 1)).filter {
            $0.from == ref.to && $0.to != ref.from && all[$0.name] != nil && all[$0.name]?.before == nil
        }
        setFollowers(ref, followers(ref) + next)
    }

    func detach(_ ref: Package.LinkRef) {
        let turning = steps.stepsTurning(ref)
        steps.changeSteps { d in
            for s in turning {
                d.drop(ref, from: s)
            }
        }
        unhook(ref)
        setFollowers(ref, [])
        steps.removeEdges { $0.from == ref.from && $0.to == ref.to }
    }

    func forget(_ name: String) {
        pairs[name]?.stop()
        pairs[name] = nil
        steps.holders[name] = nil
        all[name] = nil
    }
}
