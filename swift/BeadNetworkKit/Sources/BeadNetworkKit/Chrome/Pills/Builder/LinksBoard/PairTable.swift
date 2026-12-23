import SwiftUI

struct PairChip: View {
    let link: Link.Link
    let colour: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(colour).frame(width: 7, height: 7)
            Text(link.from + " → " + link.to).font(.system(size: 14))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .overlay(Capsule().strokeBorder(colour, lineWidth: 1.5))
    }
}

struct PairTable: View {
    let model: Builder.Model
    let step: Int

    static let col: CGFloat = 40

    var body: some View {
        let pairs = model.pairsAt(step)
        LazyVStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("each pair · tap to set")
                Spacer(minLength: 0)
                ForEach(Builder.axes, id: \.k) { Text($0.label).frame(width: Self.col) }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Card.label2)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            ForEach(pairs, id: \.name) { l in
                Divider()
                row(l)
                if model.open.contains(l.name) {
                    VStack(spacing: 0) {
                        TurnCard(model: model, link: l)
                        ChainTo(model: model, link: l)
                        ChainTail(model: model, link: l)
                    }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 10)
                        .background(Card.lit)
                }
            }
        }
    }

    static func allHead(_ model: Builder.Model, _ step: Int) -> some View {
        HStack(spacing: 8) {
            Text("all its pairs").font(.system(size: 16, weight: .semibold))
            Text("sets every pair at once").font(.system(size: 13)).foregroundStyle(Card.label2)
            Spacer(minLength: 0)
            if model.mixed(step) {
                Text("mixed").font(.system(size: 14)).foregroundStyle(Card.label2)
            }
        }
        .cardCell()
    }

    func row(_ l: Link.Link) -> some View {
        let open = model.open.contains(l.name)
        let d = model.amount(l).d
        let c = Builder.stepColour(step)
        return HStack(spacing: 0) {
            Image(systemName: open ? "chevron.down" : "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Card.label2)
                .frame(width: 22)
            PairChip(link: l, colour: c)
            Spacer(minLength: 0)
            ForEach(Builder.axes, id: \.k) { a in
                Text(d[a.k] == 0 ? "0" : Builder.signed(d[a.k]))
                    .font(.system(size: 15, weight: d[a.k] == 0 ? .regular : .bold))
                    .foregroundStyle(d[a.k] == 0 ? Card.faint : c)
                    .frame(width: Self.col)
            }
        }
        .monospacedDigit()
        .padding(.horizontal, 10)
        .frame(minHeight: 44)
        .background(open ? Card.lit : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            if open {
                model.open.remove(l.name)
            } else {
                model.open.insert(l.name)
            }
        }
    }
}
