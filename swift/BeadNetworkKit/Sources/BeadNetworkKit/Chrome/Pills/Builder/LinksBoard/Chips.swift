import SwiftUI

struct Chip: Identifiable {
    let label: String
    let lit: Bool
    let act: () -> Void
    var id: String { label }
}

struct FlowChips: View {
    let chips: [Chip]

    var body: some View {
        ChipGrid(count: chips.count) {
            ForEach(chips) { c in
                Button(c.label, action: c.act)
                    .buttonStyle(CardPill(lit: c.lit))
            }
        }
    }
}

struct ChipGrid<Content: View>: View {
    static var lazyAbove: Int { 200 }
    let count: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        if count > Self.lazyAbove {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 6) { content() }
        } else {
            Flow(spacing: 6) { content() }
        }
    }
}

struct Flow: Layout {
    var spacing: CGFloat = 6

    func rows(_ width: CGFloat, _ subviews: Subviews) -> [[(Int, CGSize)]] {
        var out: [[(Int, CGSize)]] = [[]]
        var x: CGFloat = 0
        for (i, v) in subviews.enumerated() {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width {
                out.append([])
                x = 0
            }
            out[out.count - 1].append((i, s))
            x += s.width + spacing
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rs = rows(width, subviews)
        let h = rs.map { r in r.map(\.1.height).max() ?? 0 }.reduce(0, +) + spacing * CGFloat(max(0, rs.count - 1))
        let w = rs.map { r in r.map(\.1.width).reduce(0, +) + spacing * CGFloat(max(0, r.count - 1)) }.max() ?? 0
        return CGSize(width: proposal.width ?? w, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for r in rows(bounds.width, subviews) {
            var x = bounds.minX
            let h = r.map(\.1.height).max() ?? 0
            for (i, s) in r {
                subviews[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
                x += s.width + spacing
            }
            y += h + spacing
        }
    }
}
