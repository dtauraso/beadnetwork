import SwiftUI

struct CornerButton: View {
    let label: String
    let name: String
    let on: Bool
    let action: () -> Void

    init(_ label: String, _ name: String, on: Bool, _ action: @escaping () -> Void) {
        self.label = label
        self.name = name
        self.on = on
        self.action = action
    }

    var icon: some View {
        Image(systemName: name)
            .font(.system(size: 20))
            .frame(width: Card.touch, height: Card.touch)
    }

    var body: some View {
        if on {
            Button(action: action) { icon }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .accessibilityLabel(label)
        } else {
            Button(action: action) { icon.foregroundStyle(.tint) }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel(label)
        }
    }
}
