import SwiftUI

struct DockToggle: View {
    let path: URL
    @Binding var folded: Bool

    var body: some View {
        Button {
            folded.toggle()
            ViewState.set(path, "dock-folded", folded)
        } label: {
            Canvas { c, size in
                let lw: CGFloat = 1.5
                let box = CGRect(origin: .zero, size: size).insetBy(dx: lw / 2, dy: lw / 2)
                let split = box.minY + box.height * 0.64
                if !folded {
                    c.fill(Path(CGRect(x: box.minX, y: split, width: box.width, height: box.maxY - split)), with: .color(Theme.text))
                }
                c.stroke(Path(roundedRect: box, cornerRadius: 2), with: .color(Theme.text), lineWidth: lw)
                var line = Path()
                line.move(to: CGPoint(x: box.minX, y: split))
                line.addLine(to: CGPoint(x: box.maxX, y: split))
                c.stroke(line, with: .color(Theme.text), lineWidth: lw)
            }
            .frame(width: 14, height: 14)
            .frame(minHeight: 18)
        }
        .buttonStyle(ChipStyle())
        .accessibilityLabel(folded ? "Show dock" : "Hide dock")
    }
}
