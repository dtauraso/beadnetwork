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
            Button("−", action: down).frame(width: 28)
            Group {
                if let typed {
                    TypedField(value: value, typed: typed)
                } else {
                    Text(value).foregroundStyle(faded ? Board.dimInk : Board.ink)
                }
            }
            .frame(width: 44)
            Button("＋", action: up).frame(width: 28)
        }
        .buttonStyle(.borderless)
        .font(.system(size: Board.chipPx).monospacedDigit())
        .foregroundStyle(Board.accent)
        .frame(minHeight: Board.rowH)
        .boardBox()
    }
}

struct TurnCard: View {
    let model: Builder.Model
    let link: Link.Link

    var body: some View {
        let a = model.amount(link)
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
            GridRow {
                Text("")
                Text("this step turns")
                Text("")
                Text("one press")
            }
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Board.mute)
            ForEach(Builder.axes, id: \.k) { ax in
                GridRow {
                    Text(ax.label).font(.system(size: Board.px, weight: .bold))
                    StepperCell(value: Builder.signed(a.d[ax.k]), faded: a.d[ax.k] == 0,
                                down: { model.press(link, ax.k, -1) },
                                up: { model.press(link, ax.k, 1) })
                    if ax.k == Axis.r {
                        Text("")
                    } else {
                        DialView(dial: Builder.Dial(axis: ax.k, start: 0, turn: Double(a.d[ax.k])))
                            .frame(width: 28, height: 28)
                    }
                    StepperCell(value: String(a.inc[ax.k]),
                                down: { model.increment(link, ax.k, -1) },
                                up: { model.increment(link, ax.k, 1) },
                                typed: { model.increment(link, ax.k, 0, typed: $0) })
                }
            }
        }
        .padding(10)
        .background(Board.white, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Board.guide))
    }
}
