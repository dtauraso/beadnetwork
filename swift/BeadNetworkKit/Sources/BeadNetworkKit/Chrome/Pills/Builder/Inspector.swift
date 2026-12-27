import SwiftUI

struct TypedField: View {
    let value: String
    let typed: (Double) -> Void

    @State private var draft = ""

    var body: some View {
        TextField("", text: $draft)
            .multilineTextAlignment(.center)
            #if os(iOS)
            .keyboardType(.numbersAndPunctuation)
            #endif
            .onSubmit {
                if let v = Double(draft.replacingOccurrences(of: "−", with: "-")) {
                    typed(v)
                }
                draft = value
            }
            .onAppear { draft = value }
            .onChange(of: value) { _, v in
                draft = v
            }
    }
}

struct StepperCell: View {
    let value: String
    var faded = false
    let down: () -> Void
    let up: () -> Void
    var typed: ((Double) -> Void)?

    var body: some View {
        HStack(spacing: 0) {
            key("minus", down)
            Rectangle().fill(Card.sep).frame(width: 1, height: 22)
            Group {
                if let typed {
                    TypedField(value: value, typed: typed)
                } else {
                    Text(value).foregroundStyle(faded ? Board.dimInk : Color.primary)
                }
            }
            .font(.system(size: 16, weight: .semibold).monospacedDigit())
            .frame(width: Card.touch, height: Card.touch)
            Rectangle().fill(Card.sep).frame(width: 1, height: 22)
            key("plus", up)
        }
        .background(Card.fill, in: RoundedRectangle(cornerRadius: 9))
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    func key(_ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Card.blue)
                .frame(width: Card.touch, height: Card.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TurnCard: View {
    let model: Builder.Model
    let turn: Int

    func press(_ k: String, _ sign: Int) { model.press(turn, k, sign) }

    func increment(_ k: String, _ sign: Int, typed: Double? = nil) { model.increment(turn, k, sign, typed: typed) }

    var body: some View {
        VStack(spacing: 10) {
            deltas
            NowNext(model: model, turn: turn)
        }
        .padding(10)
        .background(Board.white, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Board.guide))
    }

    var deltas: some View {
        let a = model.r.amount(turn)
        return Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                Text("")
                Text("this step adds")
                Text("")
                Text("one press")
            }
            .font(.system(size: 13))
            .foregroundStyle(Card.label2)
            ForEach(Builder.axes, id: \.k) { ax in
                GridRow {
                    Text(ax.label).font(.system(size: 16, weight: .semibold))
                    StepperCell(value: Builder.signed(a.d[ax.k]), faded: a.d[ax.k] == 0,
                                down: { press(ax.k, -1) },
                                up: { press(ax.k, 1) })
                    if ax.k == Axis.r {
                        Text("")
                    } else {
                        DialView(dial: Builder.Dial(axis: ax.k, start: 0, turn: Double(a.d[ax.k])))
                            .frame(width: 28, height: 28)
                    }
                    StepperCell(value: String(a.inc[ax.k]),
                                down: { increment(ax.k, -1) },
                                up: { increment(ax.k, 1) },
                                typed: { increment(ax.k, 0, typed: $0) })
                }
            }
        }
    }
}
