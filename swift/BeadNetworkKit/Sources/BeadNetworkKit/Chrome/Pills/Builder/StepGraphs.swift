import SwiftUI

struct StepGraphs: View {
    let graphs: [StepStore.Graph]
    let open: ([Int]) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let top = graphs.first {
                    Text(top.label).font(.system(size: Card.title, weight: .bold))
                    entries(top, size: 18, weight: .semibold)
                }
                if graphs.count > 1 {
                    Text("INNER STEPS")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Card.label2)
                        .padding(.top, 4)
                    ForEach(graphs.dropFirst(), id: \.path) { g in
                        HStack(spacing: 10) {
                            Rectangle().fill(Card.faint).frame(width: 3)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(g.label).font(.system(size: 13)).foregroundStyle(Card.label2)
                                entries(g, size: 15, weight: .regular)
                            }
                        }
                        .padding(.leading, 12)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 320)
        .frame(maxHeight: 560)
    }

    func entries(_ g: StepStore.Graph, size: CGFloat, weight: Font.Weight) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(g.chains, id: \.self) { c in
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(StepStore.lines(c), id: \.self) { line in
                        Text(line)
                    }
                }
            }
            ForEach(g.free, id: \.self) { n in
                Text("node \(n)")
            }
            if g.chains.isEmpty && g.free.isEmpty {
                Text("no links").foregroundStyle(Card.label2)
            }
        }
        .font(.system(size: size, weight: weight))
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { open(g.path) }
    }
}
