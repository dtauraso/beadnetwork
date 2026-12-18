import SwiftUI

extension Builder {
    public struct Row: Sendable, Hashable, Identifiable {
        public var link: Link.Link
        public var selected: Bool
        public var dir: Link.Angles
        public var sum: String

        public var id: String { link.name }
        public var label: String { link.from + " → " + link.to }
        public var dial: Dial { Dial.of(link.delta.angles()) }
    }

    public struct NodeRows: Sendable, Hashable, Identifiable {
        public var id: String
        public var rows: [Row]
    }
}

extension Builder.Model {
    public func nodeRows() -> [Builder.NodeRows] {
        nodes.compactMap { id in
            let ls = linksTo(id)
            if ls.isEmpty {
                return nil
            }
            let sel = node(id).selected
            return Builder.NodeRows(id: id, rows: ls.map { Builder.Row(link: $0, selected: $0.name == sel, dir: $0.dir(), sum: Builder.sum(amount($0).d)) })
        }
    }
}

struct LinkRows: View {
    let model: Builder.Model

    func toggle(_ id: String) {
        if model.open.contains(id) {
            model.open.remove(id)
        } else {
            model.open.insert(id)
        }
    }

    static let dialPx: CGFloat = 26
    static let dotPx: CGFloat = 9

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: Builder.linksLabel, trailing: "φ  θ  r")
            CardGroup {
                ForEach(model.nodeRows().flatMap(\.rows)) { r in
                    VStack(spacing: 0) {
                        row(r)
                        if model.open.contains(r.id) {
                            TurnCard(model: model, link: r.link)
                                .padding(.horizontal, 10)
                                .padding(.bottom, 10)
                                .boardPanel()
                        }
                    }
                }
            }
        }
    }

    func row(_ r: Builder.Row) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(r.selected ? Card.blue : Card.faint)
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
        .background(r.selected ? Card.lit : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            toggle(r.id)
            model.select(r.link)
        }
    }
}
