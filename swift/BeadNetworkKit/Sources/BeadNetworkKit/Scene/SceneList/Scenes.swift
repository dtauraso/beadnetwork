import Foundation

public enum Scenes {
    public struct Scene: Sendable, Hashable {
        public var name = ""
        public var dir = ""
        public var field = false
        public var upAxis = false
        public var clockDivisor = 1.0
        public var editable = false
        public var nodesDraggable = false
        public var kinds: [String] = []
        public var speedSlider = false
        public var anglesPill = false
        public var plusButton = false
        public var nodePalette = false
        public var overlaysDock = false
        public var explainer = false
        public var hiddenOverlays: [String] = []
        public var removedOverlays: [String] = []
        public var fixedOverlays: [String] = []
    }

    public static let all: [Scene] = [
        Scene(name: "ring", dir: "topology", clockDivisor: 1, editable: true, nodesDraggable: true,
              kinds: ["Input", "Time", "TimeStart", "TimeEnd", "Pulse", "PulseLeft", "PulseRight", "SelectLeft", "SelectRight"],
              speedSlider: true, anglesPill: true, plusButton: true, nodePalette: true, overlaysDock: true,
              removedOverlays: ["nodePoles", "scenePoles", "allPoleSpheres"],
              fixedOverlays: ["nodeBody", "nodeRing", "edgeVectors", "phiTicks", "thetaTicks"]),
        Scene(name: "waves", dir: "interference", field: true),
        Scene(name: "φ, θ", dir: "topology-phi-theta", clockDivisor: 8, editable: true,
              kinds: ["PhiTheta"], overlaysDock: true, explainer: true, hiddenOverlays: ["edgeVectors"],
              removedOverlays: ["nodePoles", "scenePoles", "allPoleSpheres"],
              fixedOverlays: ["nodeBody", "nodeRing"]),
        Scene(name: "alpha", dir: "topology-alpha", clockDivisor: 8, editable: true,
              kinds: ["PhiTheta"], overlaysDock: true, hiddenOverlays: ["edgeVectors"],
              removedOverlays: ["nodePoles", "scenePoles", "allPoleSpheres"],
              fixedOverlays: ["nodeBody", "nodeRing"]),
    ]

    public static let unlisted = Scene(clockDivisor: 1, speedSlider: true, anglesPill: true, nodePalette: true)

    public static func declared(_ dir: String) -> Scene? { all.first { $0.dir == dir } }

    public static func scene(for path: URL) -> Scene { declared(path.lastPathComponent) ?? unlisted }

    public static let defaultSpeed = 1.0

    public static func loadSpeed(_ root: URL) -> Double {
        Files.read(viewFilePath(root, "speed.bin"), as: Double.self) ?? defaultSpeed
    }

    public static func viewFilePath(_ root: URL, _ name: String) -> URL {
        root.appending(path: "view", directoryHint: .isDirectory).appending(path: name)
    }

    public static func selectionFilePath(_ anchor: URL) -> URL { viewFilePath(anchor, "scene/selected.bin") }
}
