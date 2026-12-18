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

    var title: String {
        entries.indices.contains(selected) ? entries[selected].scene.name : "scene"
    }

    public var body: some View {
        Menu {
            ForEach(Array(entries.enumerated()), id: \.offset) { i, e in
                Button {
                    if Self.select(entries, i, loaded: selected) {
                        open()
                    }
                } label: {
                    if i == selected {
                        Label(e.scene.name, systemImage: "checkmark")
                    } else {
                        Text(e.scene.name)
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 30)
            .foregroundStyle(Theme.text)
            .background(Theme.chip, in: RoundedRectangle(cornerRadius: Theme.radiusChip))
            .overlay(RoundedRectangle(cornerRadius: Theme.radiusChip).strokeBorder(Theme.border))
            .contentShape(RoundedRectangle(cornerRadius: Theme.radiusChip))
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
    }
}
