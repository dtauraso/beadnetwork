import SwiftUI

public struct SceneTabs: View {
    let entries: [Scenes.Entry]
    let selected: Int
    let open: @MainActor () -> Void

    public init(entries: [Scenes.Entry], selected: Int, open: @escaping @MainActor () -> Void) {
        self.entries = entries
        self.selected = selected
        self.open = open
    }

    public static func select(_ entries: [Scenes.Entry], _ i: Int, loaded: Int) -> Bool {
        guard entries.indices.contains(i), i != loaded else {
            return false
        }
        Scenes.writeSelected(entries[i])
        return true
    }

    public var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(entries.enumerated()), id: \.offset) { i, e in
                Button {
                    if Self.select(entries, i, loaded: selected) {
                        open()
                    }
                } label: {
                    Text(e.scene.name)
                        .font(.system(size: Theme.fontSize))
                        .padding(.horizontal, 10)
                        .frame(minHeight: 26)
                        .foregroundStyle(i == selected ? Theme.accentInk : Theme.text)
                        .background(i == selected ? Theme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 4))
                        .contentShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.chip, in: RoundedRectangle(cornerRadius: Theme.radiusChip))
        .overlay(RoundedRectangle(cornerRadius: Theme.radiusChip).strokeBorder(Theme.border))
    }
}
