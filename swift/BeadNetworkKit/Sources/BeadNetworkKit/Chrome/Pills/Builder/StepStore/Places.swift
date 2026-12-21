import SwiftUI

extension Builder {
    static let stepColours: [Color] = [Color(rgb: 0x007aff), Color(rgb: 0xe08a1e), Color(rgb: 0x34c759), Color(rgb: 0xaf52de)]

    static func stepColour(_ n: Int) -> Color { stepColours[max(0, n - 1) % stepColours.count] }

    struct Paint {
        var colour: Color
        var full: Bool
    }
}

extension Builder.Model {
    func inLevel(_ p: [Int], _ top: [Int]) -> Bool {
        p.starts(with: top) || (top.starts(with: p) && p.count >= steps.base.count)
    }

    func link(_ p: Package.Placed) -> Link.Link? {
        doc.nodes(at: p.at)[p.to]?.links[p.from].map { f in
            Link.Link(from: p.from, to: p.to, delta: Link.Sum(phi: f.phi, theta: f.theta, r: f.r, s: f.s), next: f.next ?? [], place: f.place)
        }
    }

    func place(_ l: Link.Link) -> Int {
        doc.link(l.from, l.to, near: full(steps.level))?.place ?? l.place
    }

    func pairsAt(_ n: Int, _ level: [Int]? = nil) -> [Link.Link] {
        let top = full(level ?? steps.level)
        return Pairs.sortLinks((scene.live.byPlace[n] ?? []).filter { inLevel($0.at, top) }.compactMap(link))
    }

    func pairCount(_ n: Int, _ level: [Int]? = nil) -> Int {
        let top = full(level ?? steps.level)
        return (scene.live.byPlace[n] ?? []).filter { inLevel($0.at, top) }.count
    }

    func mixed(_ step: Int) -> Bool {
        let held = amts[StepStore.pathKey(stepPath(step))] ?? [:]
        var ds = Set(held.values.map(\.d))
        if held.count < pairCount(step) {
            ds.insert(Builder.Amount().d)
        }
        return ds.count > 1
    }

    func controls(_ step: Int, _ l: Link.Link) -> Bool { place(l) == step }

    func pairNote(_ l: Link.Link) -> String {
        let n = place(l)
        return numbers.contains(n) ? "turned by step \(n)" : "no step \(n) in this level"
    }

    func refusePair(_ step: Int, _ l: Link.Link) -> String {
        let n = place(l)
        let who = numbers.contains(n) ? "step \(n) turns it" : "this level has no step \(n) to turn it"
        return "\(l.from) → \(l.to) is pair \(n) of its chain: step \(step) turns only pair \(step) of each chain, and \(who)"
    }

    func openStepN(_ n: Int) {
        if numbers.contains(n) {
            treeOpen(full(steps.level + [n]))
        }
    }

    var shownOrNil: Int? { steps.closed ? nil : stepShown }

    func stepPaint() -> [String: Builder.Paint] {
        let have = Set(numbers), shown = shownOrNil
        var out: [String: Builder.Paint] = [:]
        let top = full(steps.level)
        for (n, ps) in scene.live.byPlace {
            for p in ps where inLevel(p.at, top) {
                let name = p.from + "→" + p.to
                if n == shown {
                    out[name] = Builder.Paint(colour: Builder.stepColour(n), full: true)
                } else if have.contains(n) {
                    out[name] = Builder.Paint(colour: Builder.stepColour(n), full: false)
                } else {
                    out[name] = Builder.Paint(colour: Card.faint, full: false)
                }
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
