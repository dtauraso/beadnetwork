import SwiftUI

extension Builder.Model {
    public var readoutLines: [String] {
        let n = Builder.num
        var out = ["node  polar φ θ r  ref φ θ"]
        for id in nodes {
            let p = polars[id] ?? Links.PolarCounts()
            let r = ref(id)
            out.append("\(id)  \(n(p.phi)) \(n(p.theta)) \(n(p.r))  \(n(r.ticks.phi)) \(n(r.ticks.theta))")
        }
        out.append("pair  φ θ r")
        for l in links {
            let d = l.dir()
            out.append("\(l.from)→\(l.to)  \(n(d.phi)) \(n(d.theta)) \(n(d.r))")
        }
        return out
    }
}

struct ReadoutCard: View {
    let model: Builder.Model

    var body: some View {
        NetworkCard.box("numbers", "each node's polar and ref, and each pair") {
            Text(model.readoutLines.joined(separator: "\n"))
                .font(.system(size: 14).monospacedDigit())
                .textSelection(.enabled)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
