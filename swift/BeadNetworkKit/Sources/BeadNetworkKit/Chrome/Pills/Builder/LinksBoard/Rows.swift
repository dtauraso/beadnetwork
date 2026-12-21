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
        Builder.Row(link: l, dir: l.dir(), sum: stepIsParent(stepShown) || controls(stepShown, l) ? Builder.sum(amount(l).d) : pairNote(l))
    }
}

struct LinkRows: View {
    let model: Builder.Model
    let chain: Builder.Chain

    static let dialPx: CGFloat = 26
    static let dotPx: CGFloat = 9

    func toggle(_ id: String) {
        if let l = chain.links.first(where: { $0.name == id }), !model.stepIsParent(model.stepShown), !model.controls(model.stepShown, l) {
            model.openStepN(model.places(l))
            return
        }
        if model.open.contains(id) {
            model.open.remove(id)
        } else {
            model.open.insert(id)
        }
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
                if let f = chain.links.first {
                    ChainTo(model: model, link: f)
                }
                ForEach(chain.links.map(model.row)) { r in
                    VStack(spacing: 0) {
                        row(r)
                        if model.open.contains(r.id) {
                            TurnCard(model: model, link: r.link)
                                .padding(.horizontal, 4)
                                .padding(.bottom, 10)
                        }
                    }
                }
                if let l = chain.last {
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
            toggle(r.id)
        }
    }
}
