import Foundation

extension Scenes {
    public struct Entry: Sendable, Hashable {
        public let url: URL
        public let scene: Scene
    }

    public static var documents: URL { URL.documentsDirectory }

    public static var anchor: URL { URL.applicationSupportDirectory }

    public static func list(_ root: URL = documents) -> [Entry] {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
            return []
        }
        let dirs = urls.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
        let byName = Dictionary(dirs.map { ($0.lastPathComponent, $0) }, uniquingKeysWith: { a, _ in a })
        let known = all.compactMap { s in
            byName[s.dir].map { Entry(url: $0, scene: s) } ?? (s.field ? Entry(url: root.appending(path: s.dir), scene: s) : nil)
        }
        let rest = byName.keys.filter { declared($0) == nil }.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }.map { dir in
            var s = unlisted
            s.name = dir
            s.dir = dir
            return Entry(url: byName[dir]!, scene: s)
        }
        return known + rest
    }

    public static func selectedIndex(_ entries: [Entry], anchor: URL = anchor) -> Int {
        guard let selected = Files.read(selectionFilePath(anchor), as: String.self) else { return 0 }
        return entries.firstIndex { $0.scene.dir == selected }
            ?? entries.firstIndex { $0.scene.name == selected }
            ?? 0
    }

    public static func writeSelected(_ entry: Entry, anchor: URL = anchor) throws {
        try Files.writeAtomic(selectionFilePath(anchor), entry.scene.dir)
    }
}
