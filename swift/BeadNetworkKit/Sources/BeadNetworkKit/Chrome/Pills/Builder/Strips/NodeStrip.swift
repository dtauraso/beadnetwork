import SwiftUI

struct Pages: Hashable {
    var at = 0
    var past: [Int] = []

    mutating func go(_ to: Int) {
        past.append(at)
        at = to
    }

    mutating func back() { at = past.popLast() ?? 0 }

    mutating func jump(_ to: Int) {
        past = []
        at = to
    }
}

struct PageBar: View {
    @Binding var pages: Pages
    let next: Int
    let hint: String
    let find: (String) -> Int
    @State var typed = ""

    static func shows(_ pages: Pages, _ next: Int) -> Bool { pages.at != 0 || next != 0 }

    var body: some View {
        HStack(spacing: 6) {
            Button("‹") { pages.back() }
                .buttonStyle(CardPill(lit: false))
                .disabled(pages.at == 0)
            TextField(hint, text: $typed)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .font(.system(size: 15))
                .padding(.horizontal, 10)
                .frame(minHeight: 34)
                .background(Card.fill, in: RoundedRectangle(cornerRadius: 9))
                .onChange(of: typed) {
                    let to = find(typed.trimmingCharacters(in: .whitespaces))
                    if to != 0 {
                        pages.jump(to)
                    }
                }
            Button("›") { pages.go(next) }
                .buttonStyle(CardPill(lit: false))
                .disabled(next == 0)
        }
    }
}

struct NodeStrip: View {
    let model: Builder.Model
    let chip: (Int) -> Chip?
    @State var pages = Pages()

    static let size = 24

    var body: some View {
        let page = model.nodePage(from: pages.at, Self.size)
        VStack(alignment: .leading, spacing: 6) {
            FlowChips(chips: page.items.compactMap(chip))
            if PageBar.shows(pages, page.next) {
                PageBar(pages: $pages, next: page.next, hint: "node… (\(model.nodeCount))", find: model.node)
            }
        }
    }
}
