import SwiftUI

extension Builder {
    static let stepHexes: [UInt32] = [0x007aff, 0xe08a1e, 0x34c759, 0xaf52de]

    static func stepColourAt(_ n: Int) -> Int { max(0, n - 1) % stepHexes.count }

    static func stepColour(_ n: Int) -> Color { Color(rgb: stepHexes[stepColourAt(n)]) }

    struct Paint {
        var colour: Color
        var full: Bool
    }
}

extension Builder.Model {
    func stepPaint() -> [Int: Builder.Paint] {
        let shown = steps.shown
        var out: [Int: Builder.Paint] = [:]
        r.each(steps.top, .nodes) { n in
            r.each(n, .out) { l in
                let own = turn(l, in: shown), t = own != 0 ? own : turn(l, under: steps.level)
                if t != 0 {
                    out[l] = Builder.Paint(colour: Builder.stepColour(r.number(r[t, Line.turns.owner])), full: own != 0 && !steps.closed)
                } else {
                    out[l] = Builder.Paint(colour: Card.faint, full: false)
                }
            }
        }
        return out
    }

    func stepTurns() -> [Int: String] {
        guard let s = steps.shownOrNil, r.isLeaf(s) else { return [:] }
        var out: [Int: String] = [:]
        r.each(s, .turns) { t in
            let sum = Builder.sum(r.amount(t).d)
            if sum != Builder.notTurned {
                out[r[t, Line.uses.owner]] = sum
            }
        }
        return out
    }
}
