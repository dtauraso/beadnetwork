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
    func stepPaint() -> [String: Builder.Paint] {
        let shown = steps.shownOrNil
        var out: [String: Builder.Paint] = [:]
        for l in links {
            out[r.ref(l).name] = Builder.Paint(colour: Card.faint, full: false)
        }
        for (i, s) in r.all(steps.level, .steps).enumerated() {
            r.each(s, .turns) { t in
                out[r.ref(r[t, Line.uses.owner]).name] = Builder.Paint(colour: Builder.stepColour(i + 1), full: s == shown)
            }
        }
        return out
    }

    func stepTurns() -> [String: String] {
        guard let s = steps.shownOrNil, r.isLeaf(s) else { return [:] }
        var out: [String: String] = [:]
        r.each(s, .turns) { t in
            let sum = Builder.sum(r.amount(t).d)
            if sum != Builder.notTurned {
                out[r.ref(r[t, Line.uses.owner]).name] = sum
            }
        }
        return out
    }
}
