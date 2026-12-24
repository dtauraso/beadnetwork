import Foundation

extension Builder.Model {
    var linkHolders: [[Int]] {
        let p = openPath
        let b = steps.base.count
        return [steps.base] + (b < p.count ? (b + 1...p.count).map { Array(p.prefix($0)) } : [])
    }

    func showLinks() {
        let on = linkHolders, turned = doc.turns(openPath)
        let names = Pairs.sortLinks(all.values.filter { on.contains(holders[$0.name] ?? steps.base) || turned.contains($0.ref) }).map(\.name)
        if shown != names {
            shown = names
        }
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

    func unhook(_ ref: Package.LinkRef, for new: [Package.LinkRef]) {
        if let up = all[ref.name]?.before {
            setFollowers(up, followers(up).flatMap { $0 == ref ? new : [$0] })
        }
    }

    static let nodeCap = 10

    func overCap(_ ref: Package.LinkRef, in step: [Int]) -> Bool {
        let count = Set((doc.turns(step) + [ref]).flatMap { [$0.from, $0.to] }).count
        if count > Self.nodeCap {
            refused = "\(ref.name): \(pathLabel(step)) would have \(count) nodes, and a step holds at most \(Self.nodeCap)"
            return true
        }
        return false
    }

    func refuses(_ ref: Package.LinkRef, after ups: [Package.LinkRef], in step: [Int]) -> Bool {
        if doc.turns(step).contains(where: { $0.to == ref.from || $0.from == ref.to }) {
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
        holders[l.name] = steps.base
        startPair(l)
        if let p = pairs[l.name] {
            p.send(.followers(l.followers))
        } else {
            write { try Package.put(Package.linkFile(Package.dir(scene.path, steps.base), l.from, l.to), l.file) }
        }
    }

    func link(_ l: Link.Link, after up: Package.LinkRef?, in step: [Int]) {
        let ref = l.ref, level = Array(step.dropLast())
        if all[l.name] == nil {
            addLink(l)
        }
        let leaves = doc.leafSteps(level)
        if let i = leaves.firstIndex(where: { doc.turns(level + [$0]).contains(ref) }) {
            let j = leaves.firstIndex(of: step.last ?? 1) ?? leaves.count
            let moved = [ref] + chain(after: ref)
            changeSteps { $0.shift(moved, by: j - i, in: level) }
        } else {
            changeSteps { $0.turn(ref, in: step) }
        }
        unhook(ref, for: [])
        guard let up else {
            return
        }
        let later = followers(up).filter { $0.from == ref.to }
        let moved = later.flatMap { [$0] + chain(after: $0) }
        changeSteps { $0.shift(moved, by: 1, in: level) }
        setFollowers(up, followers(up).filter { !later.contains($0) } + [ref])
        setFollowers(ref, followers(ref) + later)
    }

    func detach(_ ref: Package.LinkRef) {
        let later = chain(after: ref)
        let turning = doc.world(steps.base).filter { doc.turns($0).contains(ref) }
        changeSteps { d in
            for level in Set(turning.map { Array($0.dropLast()) }) {
                d.shift(later, by: -1, in: level)
            }
            for s in turning {
                d.drop(ref, from: s)
            }
        }
        unhook(ref, for: followers(ref))
        setFollowers(ref, [])
        removeEdges { $0.from == ref.from && $0.to == ref.to }
        open.remove(ref.name)
    }

    func forget(_ name: String) {
        pairs[name]?.stop()
        pairs[name] = nil
        holders[name] = nil
        all[name] = nil
    }
}
