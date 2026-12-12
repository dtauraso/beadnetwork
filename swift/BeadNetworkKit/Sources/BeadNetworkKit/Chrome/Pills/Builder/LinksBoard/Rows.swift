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

    static let dialPx: CGFloat = 20
    static let dotPx: CGFloat = 8

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
            GridRow {
                Text("")
                Text("pair")
                Text("turn")
                Text("")
                Text("φ").gridColumnAlignment(.trailing)
                Text("θ").gridColumnAlignment(.trailing)
                Text("r").gridColumnAlignment(.trailing)
            }
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Board.mute)
            ForEach(model.nodeRows()) { n in
                Rectangle().fill(Board.hair).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                ForEach(n.rows) { r in
                    GridRow {
                        Circle()
                            .fill(r.selected ? DialView.accent : .clear)
                            .frame(width: Self.dotPx, height: Self.dotPx)
                        Text(r.label)
                        Text(r.sum).foregroundStyle(r.sum == Builder.notTurned ? Board.mute : Board.ink)
                        DialView(dial: r.dial)
                            .frame(width: Self.dialPx, height: Self.dialPx)
                        Text(Builder.num(r.dir.phi))
                        Text(Builder.num(r.dir.theta))
                        Text(Builder.num(r.dir.r))
                    }
                    .font(.system(size: Board.px).monospacedDigit())
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggle(r.id)
                        model.select(r.link)
                    }
                    if model.open.contains(r.id) {
                        TurnCard(model: model, link: r.link)
                    }
                }
            }
        }
    }
}
