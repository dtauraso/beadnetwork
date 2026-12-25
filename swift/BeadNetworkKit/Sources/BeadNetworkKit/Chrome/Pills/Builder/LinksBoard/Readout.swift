import SwiftUI

extension Builder.Model {
    func readoutNode(_ i: Int) -> String {
        let n = Builder.num, at = r.place(i), p = at.polar, t = at.ref.ticks
        return "\(at.id)  \(n(p.phi)) \(n(p.theta)) \(n(p.r))  \(n(t.phi)) \(n(t.theta))"
    }

    func readoutPair(_ i: Int) -> String {
        let n = Builder.num, l = r.link(i), d = l.dir()
        return "\(l.from)→\(l.to)  \(n(d.phi)) \(n(d.theta)) \(n(d.r))"
    }
}

struct Readout: View {
    let model: Builder.Model
    let pairs: Bool
    @State var pages = Pages()

    static let size = 60

    var body: some View {
        let page = pairs ? model.linkPage(from: pages.at, Self.size) : model.nodePage(from: pages.at, Self.size)
        let head = pairs ? "pair  φ θ r" : "node  polar φ θ r  ref φ θ"
        VStack(alignment: .leading, spacing: 10) {
            Text(([head] + page.items.map(pairs ? model.readoutPair : model.readoutNode)).joined(separator: "\n"))
                .font(.system(size: 14).monospacedDigit())
                .textSelection(.enabled)
            if PageBar.shows(pages, page.next) {
                PageBar(pages: $pages, next: page.next, hint: pairs ? "link, as 1-2…" : "node…",
                        find: pairs ? model.typedLink : model.node)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: pairs) { pages = Pages() }
    }
}
