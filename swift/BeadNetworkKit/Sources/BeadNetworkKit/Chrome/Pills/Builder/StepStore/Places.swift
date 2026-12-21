import SwiftUI

extension Builder {
    static let stepColours: [Color] = [Color(rgb: 0x007aff), Color(rgb: 0xe08a1e), Color(rgb: 0x34c759), Color(rgb: 0xaf52de)]

    static func stepColour(_ n: Int) -> Color { stepColours[max(0, n - 1) % stepColours.count] }

    struct Paint {
        var colour: Color
        var full: Bool
    }

    struct LevelPairs {
        var links: [Link.Link] = []
        var places: [String: Set<Int>] = [:]

        func at(_ n: Int) -> [Link.Link] { links.filter { places[$0.name]?.contains(n) == true } }
    }

    static func list(_ ns: [Int]) -> String { ns.map(String.init).joined(separator: ", ") }
}

extension Builder.Model {
    func below(_ p: [Int]) -> [[Int]] {
        doc.numbers(p).flatMap { n in [p + [n]] + below(p + [n]) }
    }

    func levelPairs(_ level: [Int]? = nil) -> Builder.LevelPairs {
        let top = full(level ?? steps.level)
        let holders = (steps.base.count...top.count).map { Array(top.prefix($0)) } + below(top)
        var ups: [String: Set<String>] = [:]
        var starts: Set<String> = []
        var byName: [String: Link.Link] = [:]
        for at in holders {
            for (to, n) in doc.nodes(at: at) {
                for (from, f) in n.links {
                    let l = Link.Link(from: from, to: to, delta: Link.Sum(phi: f.phi, theta: f.theta, r: f.r, s: f.s), chainedFrom: f.chainedFrom)
                    byName[l.name] = byName[l.name] ?? l
                    if let u = l.upstream {
                        ups[l.name, default: []].insert(u)
                    } else {
                        starts.insert(l.name)
                    }
                }
            }
        }
        func places(_ name: String, _ seen: Set<String>) -> Set<Int> {
            var out: Set<Int> = []
            if starts.contains(name) {
                out.insert(1)
            }
            for u in ups[name] ?? [] where !seen.contains(u) {
                if byName[u] == nil {
                    out.insert(1)
                } else {
                    out.formUnion(places(u, seen.union([u])).map { $0 + 1 })
                }
            }
            return out
        }
        var out = Builder.LevelPairs(links: Pairs.sortLinks(Array(byName.values)))
        for name in byName.keys {
            out.places[name] = places(name, [name])
        }
        return out
    }

    func places(_ l: Link.Link) -> [Int] { (levelPairs().places[l.name] ?? []).sorted() }

    func pairsAt(_ n: Int, _ level: [Int]? = nil) -> [Link.Link] { levelPairs(level).at(n) }

    func controls(_ step: Int, _ l: Link.Link) -> Bool { places(l).contains(step) }

    func pairNote(_ l: Link.Link) -> String {
        let ns = places(l), have = ns.filter(numbers.contains)
        if have.isEmpty {
            return ns.isEmpty ? "in no chain of this level" : "no step \(Builder.list(ns)) in this level"
        }
        return "turned by step\(have.count > 1 ? "s" : "") \(Builder.list(have))"
    }

    func refusePair(_ step: Int, _ l: Link.Link) -> String {
        let ns = places(l), have = ns.filter(numbers.contains)
        let who = have.isEmpty ? "this level has no step \(Builder.list(ns)) to turn it" : "step\(have.count > 1 ? "s" : "") \(Builder.list(have)) turn\(have.count > 1 ? "" : "s") it"
        return "\(l.from) → \(l.to) is pair \(Builder.list(ns)) of its chains: step \(step) turns only pair \(step) of each chain, and \(who)"
    }

    func openStepN(_ ns: [Int]) {
        guard let n = ns.first(where: numbers.contains) else { return }
        treeOpen(full(steps.level + [n]))
    }

    var shownOrNil: Int? { steps.closed ? nil : stepShown }

    func stepPaint() -> [String: Builder.Paint] {
        let have = Set(numbers), shown = shownOrNil
        var out: [String: Builder.Paint] = [:]
        for (name, ns) in levelPairs().places {
            if let s = shown, ns.contains(s) {
                out[name] = Builder.Paint(colour: Builder.stepColour(s), full: true)
            } else if let n = ns.filter(have.contains).min() {
                out[name] = Builder.Paint(colour: Builder.stepColour(n), full: false)
            } else {
                out[name] = Builder.Paint(colour: Card.faint, full: false)
            }
        }
        return out
    }

    func stepTurns() -> [String: String] {
        guard let s = shownOrNil, !stepIsParent(s) else { return [:] }
        var out: [String: String] = [:]
        for l in pairsAt(s) {
            let t = Builder.sum(amountAt(stepPath(s), StepStore.Edge(from: l.from, to: l.to)).d)
            if t != Builder.notTurned {
                out[l.name] = t
            }
        }
        return out
    }
}
