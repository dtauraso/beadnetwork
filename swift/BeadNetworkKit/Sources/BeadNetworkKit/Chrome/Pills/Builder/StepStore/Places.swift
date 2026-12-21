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
    public func place(_ l: Link.Link) -> Int { upstreamOf(l).count }

    func pairsAt(_ n: Int) -> [Link.Link] { links.filter { place($0) == n } }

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
        guard numbers.contains(n) else { return }
        treeOpen(full(steps.level + [n]))
    }

    var shownOrNil: Int? { steps.closed ? nil : stepShown }

    func stepPaint() -> [String: Builder.Paint] {
        let have = Set(numbers), shown = shownOrNil
        var out: [String: Builder.Paint] = [:]
        for l in links {
            let n = place(l)
            out[l.name] = have.contains(n) ? Builder.Paint(colour: Builder.stepColour(n), full: n == shown) : Builder.Paint(colour: Card.faint, full: false)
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
