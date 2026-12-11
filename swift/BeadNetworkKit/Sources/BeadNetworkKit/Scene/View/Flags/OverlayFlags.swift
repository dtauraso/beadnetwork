import Foundation

public enum OverlayFlags {
    public static let names = [
        "tori", "scenePoles", "nodePoles", "handholds", "labelsGlobal", "overlays", "nodeBody",
        "nodeRing", "edgeVectors", "nodePoleSphere", "allPoleSpheres", "phiTicks", "thetaTicks",
    ]
    static let defaultOff: Set<String> = ["allPoleSpheres"]
    static let blockRelPath = "overlays.bin"

    public struct State: Sendable, Hashable {
        var on: [String: Bool]

        public subscript(_ name: String) -> Bool {
            get { on[name] ?? false }
            set { on[name] = newValue }
        }
    }

    public static func defaults() -> State {
        State(on: Dictionary(uniqueKeysWithValues: names.map { ($0, !defaultOff.contains($0)) }))
    }

    static func path(_ root: URL) -> URL { Scenes.viewFilePath(root, blockRelPath) }

    public static func forScene(_ s: State, _ scene: Scenes.Scene) -> State {
        var out = s
        for f in scene.fixedOverlays {
            out[f] = true
        }
        for f in scene.removedOverlays {
            out[f] = false
        }
        return out
    }

    public static func toggleable(_ scene: Scenes.Scene) -> [String] {
        let untoggled = Set(scene.hiddenOverlays + scene.fixedOverlays + scene.removedOverlays)
        return names.filter { !untoggled.contains($0) }
    }

    public static func load(_ root: URL) -> State {
        var s = defaults()
        guard let raw = Files.mapped(path(root)) else {
            return s
        }
        let b = [UInt8](raw)
        var off = 0
        for name in names {
            if off == b.count {
                break
            }
            guard off + 4 <= b.count else {
                return defaults()
            }
            let n = Int(b[off]) | Int(b[off + 1]) << 8 | Int(b[off + 2]) << 16 | Int(b[off + 3]) << 24
            off += 4
            guard off + n <= b.count else {
                return defaults()
            }
            if n >= 1 {
                s[name] = b[off] != 0
            }
            off += n
        }
        return s
    }

    public static func save(_ root: URL, _ s: State) {
        var out = Data()
        for name in names {
            out.append(contentsOf: [1, 0, 0, 0, s[name] ? 1 : 0])
        }
        do {
            try Files.writeBytesAtomic(path(root), out)
        } catch {
            Files.logPersistErr("OverlayFlags.save", path(root), error)
        }
    }

    public static let dockLabel = "Overlays"

    public static let dockRows: [(name: String, flags: [String])] = [
        ("guidelines", ["overlays"]),
        ("node", ["nodeBody", "nodeRing"]),
        ("node poles", ["nodePoles", "nodePoleSphere"]),
        ("scene poles", ["scenePoles", "allPoleSpheres"]),
        ("guides", ["tori", "handholds"]),
        ("vectors", ["edgeVectors"]),
        ("ticks", ["phiTicks", "thetaTicks"]),
        ("labels", ["labelsGlobal"]),
    ]

    public static func label(_ name: String) -> String {
        switch name {
        case "tori": "◎ rings"
        case "scenePoles": "⊹ scene poles"
        case "nodePoles": "⊹ node poles"
        case "handholds": "⊙ grips"
        case "labelsGlobal": "▴ labels"
        case "overlays": "guidelines"
        case "nodeBody": "● body"
        case "nodeRing": "○ ring"
        case "edgeVectors": "➜ edge vectors"
        case "nodePoleSphere": "◍ pole sphere"
        case "allPoleSpheres": "◍ all pole spheres"
        case "phiTicks": "φ ticks"
        case "thetaTicks": "θ ticks"
        default: name
        }
    }
}
