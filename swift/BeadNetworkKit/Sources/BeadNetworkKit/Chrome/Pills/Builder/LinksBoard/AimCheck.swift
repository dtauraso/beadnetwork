import SwiftUI

extension Builder.Model {
    func dropMisaimed() {
        let feeds = Set(links.map(\.from))
        for l in links where feeds.contains(l.to) {
            guard let ap = polars[l.from], let bp = polars[l.to] else {
                continue
            }
            let s = l.delta.per, n = LinkSpace.turnTicks * s
            let m = frame.aim(from: ap, to: bp, ref: ref(l.from), s: s)
            if let m, m.whole {
                continue
            }
            func shown(_ v: Double) -> String { String(format: "%.2f", v) }
            let need = m.map { "φ \(shown($0.phi)) and θ \(shown($0.theta)) of the \(n) ticks in a turn at s \(s)" } ?? "a φ θ between two nodes at the same place"
            refused = "\(l.name) removed: \(l.to) feeds other pairs, and to reach it from \(l.from) as \(l.from)'s ref stands, this link would need \(need), which are not whole ticks"
            unlink(l.from, l.to)
        }
    }
}
