import SwiftUI

struct StepperCell: View {
    let value: String
    var faded = false
    let down: () -> Void
    let up: () -> Void
    var typed: ((Double) -> Void)?

    @State private var draft = ""
    @FocusState private var editing: Bool

    var body: some View {
        HStack(spacing: 0) {
            Button("−", action: down).frame(width: 28)
            Group {
                if let typed {
                    TextField("", text: $draft)
                        .multilineTextAlignment(.center)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        #endif
                        .focused($editing)
                        .onSubmit {
                            if let v = Double(draft.replacingOccurrences(of: "−", with: "-")) {
                                typed(v)
                            }
                            draft = value
                        }
                        .onAppear { draft = value }
                        .onChange(of: value) { _, v in
                            if !editing { draft = v }
                        }
                } else {
                    Text(value).foregroundStyle(faded ? .secondary : .primary)
                }
            }
            .frame(width: 44)
            Button("＋", action: up).frame(width: 28)
        }
        .buttonStyle(.borderless)
        .font(.system(size: 14).monospacedDigit())
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 5).stroke(DialView.guide))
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
            .font(.caption)
            .foregroundStyle(.secondary)
            ForEach(Builder.axes, id: \.k) { ax in
                GridRow {
                    Text(ax.label).font(.body.weight(.semibold))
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
        .background(.white, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(DialView.guide))
    }
}
