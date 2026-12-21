import SwiftUI

extension Builder {
    public struct Row: Sendable, Hashable, Identifiable {
        public var link: Link.Link
        public var dir: Link.Angles
        public var sum: String

        public var id: String { link.name }
        public var label: String { link.from + " → " + link.to }
        public var dial: Dial { Dial.of(link.delta.angles()) }
    }
}

extension Builder.Model {
    func row(_ l: Link.Link) -> Builder.Row {
        Builder.Row(link: l, dir: l.dir(), sum: Builder.sum(amount(l).d))
    }
}

struct LinkRows: View {
    let model: Builder.Model
    let chain: Builder.Chain
    let only: String?

    static let dialPx: CGFloat = 26
    static let dotPx: CGFloat = 9

    var shown: [Link.Link] {
        only.map { o in chain.links.filter { $0.name == o } } ?? chain.links
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: Builder.linksLabel, trailing: "φ  θ  r")
            CardGroup {
                Text(chain.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Card.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.top, 10)
                if let f = chain.links.first, shown.contains(f) {
                    ChainTo(model: model, link: f)
                }
                ForEach(shown.map(model.row)) { r in
                    VStack(spacing: 0) {
                        row(r)
                        if only != nil {
                            TurnCard(model: model, link: r.link)
                                .padding(.horizontal, 4)
                                .padding(.bottom, 10)
                        }
                    }
                }
                if let l = chain.last, shown.contains(l) {
                    ChainTail(model: model, link: l)
                }
            }
        }
    }

    func row(_ r: Builder.Row) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Card.blue)
                .frame(width: Self.dotPx, height: Self.dotPx)
            Text(r.label).font(.system(size: 16, weight: .semibold))
            Text(r.sum)
                .font(.system(size: 14))
                .foregroundStyle(Card.label2)
                .lineLimit(1)
            Spacer(minLength: 0)
            DialView(dial: r.dial)
                .frame(width: Self.dialPx, height: Self.dialPx)
            Text([r.dir.phi, r.dir.theta, r.dir.r].map(Builder.num).joined(separator: " "))
                .font(.system(size: 16))
                .frame(width: 86, alignment: .trailing)
        }
        .monospacedDigit()
        .cardCell()
        .contentShape(Rectangle())
        .onTapGesture {
            model.pickLink(r.id)
        }
    }
}
