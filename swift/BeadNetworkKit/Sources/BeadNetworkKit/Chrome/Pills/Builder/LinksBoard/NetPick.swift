import SwiftUI

extension Builder {
    public static let netNodes = "nodes"
    public static let netMove = "move"
    public static let netNumbers = "numbers"
    static let netSections = [netNodes, netMove, netNumbers]

    static func netSub(_ sec: String) -> String {
        switch sec {
        case netNodes: "each node's reference Δφ and Δθ, which turn every link out of it"
        case netMove: "to any step; it runs while that step or one inside it is open"
        default: "each node's polar and ref, and each pair"
        }
    }
}

extension Builder.Cards {
    func netList(_ sec: String) -> [String] {
        switch sec {
        case Builder.netNodes: model.nodes
        case Builder.netMove: model.links.map { model.r.ref($0).name }
        default: ["nodes", "pairs"]
        }
    }

    func netChosen(_ sec: String) -> String? {
        let p = netItem[sec]
        switch sec {
        case Builder.netNodes: return p.flatMap { model.node($0) != 0 ? $0 : nil } ?? model.firstNode
        case Builder.netMove:
            let l = model.firstLink
            return p.flatMap { model.shows(model.link($0)) ? $0 : nil } ?? (l == 0 ? nil : model.r.ref(l).name)
        default: return p ?? "nodes"
        }
    }

    var netLit: Builder.Lit {
        guard let p = netChosen(netPick) else {
            return Builder.Lit()
        }
        switch netPick {
        case Builder.netNodes: return Builder.Lit(nodes: [p])
        case Builder.netMove:
            let l = model.link(p), ends = model.r.ref(l)
            return Builder.Lit(nodes: [ends.from, ends.to], links: [l])
        default: return Builder.Lit()
        }
    }
}

struct NetworkHead: View {
    let model: Builder.Model
    @Environment(Builder.Cards.self) var cards
    @State var wide: CGFloat = 360

    var body: some View {
        @Bindable var cards = cards
        VStack(alignment: .leading, spacing: 10) {
            if NetGraph.shows(model) {
                CardGroup {
                    let g = NetGraph(model: model, lit: cards.netLit)
                    g.frame(height: NetGraph.height(g.pts, wide - 12)).padding(6)
                }
            }
            Picker("", selection: $cards.netPick) {
                ForEach(Builder.netSections, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            if let pick = cards.netChosen(cards.netPick) {
                ItemPicker(items: { cards.netList(cards.netPick) }, pick: pick) { cards.netItem[cards.netPick] = $0 }
            }
            Text(Builder.netSub(cards.netPick))
                .font(.system(size: 13))
                .foregroundStyle(Card.label2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wide = $0 }
    }
}

struct ItemPicker: View {
    let items: () -> [String]
    let pick: String
    let choose: (String) -> Void
    @State var open = false
    @State var find = ""
    @FocusState var focused: Bool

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

    var list: some View {
        let all = items().sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        let shown = find.isEmpty ? all : all.filter { $0.contains(find) }
        let numeric = all.allSatisfy { !$0.isEmpty && $0.allSatisfy { $0.isNumber || $0 == "→" } }
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Card.label2)
                TextField("Search", text: $find)
                    .focused($focused)
                    .autocorrectionDisabled()
                    .digits(numeric)
                Text(find.isEmpty ? "\(all.count) items" : "\(shown.count) of \(all.count)")
                    .font(.system(size: 13)).foregroundStyle(Card.label2)
            }
            .padding(10)
            .background(Card.fill, in: RoundedRectangle(cornerRadius: 9))
            .padding(8)
            Rectangle().fill(Card.sep).frame(height: 1)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(shown, id: \.self) { x in
                        Button { choose(x); open = false } label: { row(x) }.buttonStyle(.plain)
                        Rectangle().fill(Card.sep).frame(height: 1).padding(.leading, 14)
                    }
                }
            }
            .frame(height: min(360, CGFloat(shown.count) * (Card.touch + 1)))
        }
        .frame(width: 240)
        .onAppear { find = ""; focused = true }
        .onDisappear { find = "" }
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

extension View {
    @ViewBuilder func digits(_ on: Bool) -> some View {
        #if os(iOS)
        keyboardType(on ? .numberPad : .default)
        #else
        self
        #endif
    }
}
