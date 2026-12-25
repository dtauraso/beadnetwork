import SwiftUI

struct ItemPicker: View {
    let model: Builder.Model
    let sec: String
    let pick: String
    let choose: (String) -> Void
    @State var open = false
    @State var pages = Pages()

    static let size = 60

    var body: some View {
        HStack(spacing: 10) {
            Button { open = true } label: {
                HStack(spacing: 6) {
                    Text(pick).font(.system(size: 16, weight: .semibold))
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold))
                }
            }
            .buttonStyle(CardPill(lit: open))
            .popover(isPresented: $open) { list.presentationCompactAdaptation(.popover) }
        }
    }

    @ViewBuilder var list: some View {
        switch sec {
        case Builder.netNodes:
            let page = model.nodePage(from: pages.at, Self.size)
            rows(page.items.map(model.r.text), page.next, "node… (\(model.nodeCount))", model.node)
        case Builder.netMove:
            let page = model.linkPage(from: pages.at, Self.size)
            rows(page.items.map { model.r.ref($0).name }, page.next, "link, as 1-2…", model.typedLink)
        default:
            rows(["nodes", "pairs"], 0, "") { _ in 0 }
        }
    }

    func rows(_ names: [String], _ next: Int, _ hint: String, _ find: @escaping (String) -> Int) -> some View {
        VStack(spacing: 0) {
            if PageBar.shows(pages, next) {
                PageBar(pages: $pages, next: next, hint: hint, find: find).padding(8)
                Rectangle().fill(Card.sep).frame(height: 1)
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(names, id: \.self) { x in
                        Button { choose(x); open = false } label: { row(x) }.buttonStyle(.plain)
                        Rectangle().fill(Card.sep).frame(height: 1).padding(.leading, 14)
                    }
                }
            }
            .frame(height: min(360, CGFloat(names.count) * (Card.touch + 1)))
        }
        .frame(width: 260)
        .onDisappear { pages = Pages() }
    }

    func row(_ x: String) -> some View {
        HStack(spacing: 6) {
            Text(x == pick ? "✓" : "").frame(width: 16)
            Text(x)
            Spacer()
        }
        .font(.system(size: 16, weight: x == pick ? .semibold : .regular))
        .foregroundStyle(x == pick ? Card.blue : Color.primary)
        .padding(.horizontal, 12)
        .frame(minHeight: Card.touch)
        .contentShape(Rectangle())
    }
}
