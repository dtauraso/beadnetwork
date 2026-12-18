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
                let on = i == selected
                Button {
                    if Self.select(entries, i, loaded: selected) {
                        open()
                    }
                } label: {
                    Text(e.scene.name)
                        .font(.system(size: 15, weight: on ? .semibold : .medium))
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .foregroundStyle(on ? Color.black : Color(rgb: 0x3c3c43))
                        .background(on ? Color.white : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                        .shadow(color: .black.opacity(on ? 0.12 : 0), radius: 1.5, y: 1)
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color(rgb: 0x767680).opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        .environment(\.colorScheme, .light)
    }
}
