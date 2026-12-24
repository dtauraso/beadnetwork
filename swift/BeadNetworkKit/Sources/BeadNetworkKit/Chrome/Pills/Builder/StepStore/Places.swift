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
    func turns(_ n: Int, _ level: [Int]? = nil) -> [Package.LinkRef] {
        doc.turns(full((level ?? steps.level) + [n]))
    }

    func pairsAt(_ n: Int, _ level: [Int]? = nil) -> [Link.Link] {
        doc.links(full((level ?? steps.level) + [n]))
    }

    func pairCount(_ n: Int) -> Int { turns(n).count }

    func mixed(_ step: Int) -> Bool {
        let held = amts[StepStore.pathKey(stepPath(step))] ?? [:]
        var ds = Set(held.values.map(\.d))
        if held.count < pairCount(step) {
            ds.insert(Builder.Amount().d)
        }
        return ds.count > 1
    }

    func controls(_ step: Int, _ l: Link.Link) -> Bool {
        turns(step).contains(Package.LinkRef(from: l.from, to: l.to))
    }

    func refusePair(_ step: Int, _ l: Link.Link) -> String {
        let who = numbers.first { controls($0, l) }.map { "step \($0) does" } ?? "no step here does"
        return "step \(step) does not turn \(l.from) → \(l.to): \(who)"
    }

    var shownOrNil: Int? { steps.closed ? nil : stepShown }

    func stepPaint() -> [String: Builder.Paint] {
        let shown = shownOrNil
        var out: [String: Builder.Paint] = [:]
        for l in links {
            out[l.name] = Builder.Paint(colour: Card.faint, full: false)
        }
        for n in numbers {
            for r in turns(n) {
                out[r.from + "→" + r.to] = Builder.Paint(colour: Builder.stepColour(n), full: n == shown)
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
