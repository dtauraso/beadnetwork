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
        do {
            try Scenes.writeSelected(entries[i])
        } catch {
            FileHandle.standardError.write(Data("scene tab: could not persist selection to \(Scenes.selectionFilePath(Scenes.anchor).path): \(error) — staying on the current scene\n".utf8))
            return false
        }
        return true
    }

    public var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(entries.enumerated()), id: \.offset) { i, e in
                Button {
                    if Self.select(entries, i, loaded: selected) {
                        open()
                    }
                } label: {
                    Text(e.scene.name)
                        .font(.callout.weight(i == selected ? .semibold : .regular))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .foregroundStyle(i == selected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                        .background(i == selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.thinMaterial, in: Capsule())
    }
}
