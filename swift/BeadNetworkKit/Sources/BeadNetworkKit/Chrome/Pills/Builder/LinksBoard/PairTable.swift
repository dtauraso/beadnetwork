import SwiftUI

struct PairChip: View {
    let link: Package.LinkRef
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
    @Environment(Builder.Cards.self) var cards

    static let col: CGFloat = 40

    var body: some View {
        let colour = Builder.stepColour(model.r.number(step))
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
            ForEach(model.r.all(step, .turns), id: \.self) { t in
                Divider()
                PairRow(model: model, turn: t, colour: colour)
                if cards.open.contains(model.r[t, Line.uses.owner]) {
                    VStack(spacing: 8) {
                        TurnCard(model: model, turn: t)
                        PairNetwork(model: model, link: model.r[t, Line.uses.owner])
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                    .background(Card.lit)
                }
            }
        }
    }

    static func allHead(_ steps: Builder.Steps, _ step: Int) -> some View {
        HStack(spacing: 8) {
            Text("all its pairs").font(.system(size: 16, weight: .semibold))
            Text("sets every pair at once").font(.system(size: 13)).foregroundStyle(Card.label2)
            Spacer(minLength: 0)
            if steps.mixed(step) {
                Text("mixed").font(.system(size: 14)).foregroundStyle(Card.label2)
            }
        }
        .cardCell()
    }
}

struct PairRow: View {
    let model: Builder.Model
    let turn: Int
    let colour: Color
    @Environment(Builder.Cards.self) var cards

    var body: some View {
        let link = model.r[turn, Line.uses.owner], open = cards.open.contains(link), d = model.r.amount(turn).d
        HStack(spacing: 0) {
            Image(systemName: open ? "chevron.down" : "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Card.label2)
                .frame(width: 22)
            PairChip(link: model.r.ref(link), colour: colour)
            Spacer(minLength: 0)
            ForEach(Builder.axes, id: \.k) { a in
                Text(d[a.k] == 0 ? "0" : Builder.signed(d[a.k]))
                    .font(.system(size: 15, weight: d[a.k] == 0 ? .regular : .bold))
                    .foregroundStyle(d[a.k] == 0 ? Card.faint : colour)
                    .frame(width: PairTable.col)
            }
        }
        .monospacedDigit()
        .padding(.horizontal, 10)
        .frame(minHeight: 44)
        .background(open ? Card.lit : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { cards.flip(link) }
    }
}
