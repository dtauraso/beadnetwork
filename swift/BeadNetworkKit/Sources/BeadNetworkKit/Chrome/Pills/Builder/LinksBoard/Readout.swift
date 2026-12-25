import SwiftUI

extension Builder.Model {
    public var readoutNodes: [String] {
        let n = Builder.num
        var out = ["node  polar φ θ r  ref φ θ"]
        for id in nodes {
            let p = place(id).polar, t = place(id).ref.ticks
            out.append("\(id)  \(n(p.phi)) \(n(p.theta)) \(n(p.r))  \(n(t.phi)) \(n(t.theta))")
        }
        return out
    }

    public var readoutPairs: [String] {
        let n = Builder.num
        var out = ["pair  φ θ r"]
        for l in links.map(r.link) {
            let d = l.dir()
            out.append("\(l.from)→\(l.to)  \(n(d.phi)) \(n(d.theta)) \(n(d.r))")
        }
        return out
    }
}

struct Readout: View {
    let lines: [String]

    var body: some View {
        Text(lines.joined(separator: "\n"))
            .font(.system(size: 14).monospacedDigit())
            .textSelection(.enabled)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
