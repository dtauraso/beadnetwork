import SwiftUI

struct Dock: View {
    struct Tab {
        let label: String
        let content: AnyView
    }

    let path: URL
    let tabs: [Tab]
    @State private var tab = ""
    @State private var folded = false
    @State private var height: CGFloat = 280
    @State private var grabbed: CGFloat?

    static let minH: CGFloat = 80

    var shown: Tab? {
        tabs.first { $0.label == tab } ?? tabs.first
    }

    var bar: some View {
        HStack(spacing: 4) {
            ForEach(tabs, id: \.label) { t in
                Button(t.label) {
                    tab = t.label
                    folded = false
                    ViewState.set(path, "dock-tab", t.label)
                }
                .buttonStyle(ChipStyle(active: t.label == shown?.label))
            }
            Spacer(minLength: 0)
            Button(folded ? "▲" : "▼") {
                folded.toggle()
                ViewState.set(path, "dock-folded", folded)
            }
            .buttonStyle(ChipStyle())
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .background(Theme.surface)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.border).frame(height: 1)
        }
        .gesture(
            DragGesture(minimumDistance: 4, coordinateSpace: .global)
                .onChanged { g in
                    let from = grabbed ?? (folded ? 0 : height)
                    grabbed = from
                    let h = from - g.translation.height
                    folded = h < Self.minH
                    if !folded {
                        height = h
                    }
                }
                .onEnded { _ in
                    grabbed = nil
                    ViewState.set(path, "dock-height", Double(height))
                    ViewState.set(path, "dock-folded", folded)
                }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            bar
            if !folded, let shown {
                shown.content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .frame(height: height)
                    .boardPanel()
            }
        }
        .onAppear {
            tab = ViewState.string(path, "dock-tab") ?? ""
            folded = ViewState.bool(path, "dock-folded") ?? false
            height = ViewState.double(path, "dock-height").map { CGFloat($0) } ?? height
        }
    }
}

struct SheetCell: ButtonStyle {
    var on = false
    var dim = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Board.px, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, 6)
            .frame(minHeight: Board.rowH)
            .foregroundStyle(dim ? Board.mute : Board.ink)
            .background(on ? Board.on : Board.white, in: RoundedRectangle(cornerRadius: 3))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Board.edge))
            .contentShape(RoundedRectangle(cornerRadius: 3))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SheetGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: Board.smallPx))
                .foregroundStyle(Board.mute)
            content
        }
        .padding(12)
    }
}
