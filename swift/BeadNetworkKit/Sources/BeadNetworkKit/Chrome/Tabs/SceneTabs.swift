import SwiftUI

public enum SceneTabs {
    public static func select(_ entries: [Scenes.Entry], _ i: Int, loaded: Int) -> Bool {
        guard entries.indices.contains(i), i != loaded else {
            return false
        }
        Scenes.writeSelected(entries[i])
        return true
    }
}
