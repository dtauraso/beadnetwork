import Foundation
import Observation

public enum Builder {
    public static let linksLabel = "Links"

    public static func num(_ v: Double) -> String {
        let v = abs(v) < 5e-4 ? 0 : v
        if v == v.rounded(.towardZero) {
            return String(Int(v))
        }
        return String(format: "%.2f", (v * 100).rounded() / 100)
    }

    @MainActor
    @Observable
    public final class Model {
        public let scene: Startup.Scene
        let steps: Builder.Steps
        var pairs: [Int: LivePair] = [:]
        var moving = 0
        var openLinks: Set<Int> = []
        @ObservationIgnored var listening = false

        struct LivePair {
            let handle: Pairs.Handle
            let listener: Task<Void, Never>
        }

        public init(scene: Startup.Scene) {
            self.scene = scene
            steps = Builder.Steps(scene)
        }

        func node(_ id: String) -> Int { r.node(id, in: scene.top) }

        func link(_ name: String) -> Int {
            let ends = name.split(separator: "→").map { node(String($0)) }
            return ends.count == 2 && ends[0] != 0 && ends[1] != 0 ? r.link(from: ends[0], to: ends[1]) : 0
        }

        public func listenToPairs() {
            if listening {
                return
            }
            listening = true
            for (n, h) in scene.places {
                listen(n, h)
            }
            r.each(scene.top, .nodes) { r.each($0, .out, startPair) }
        }

        var r: Records { steps.r }

        var stage: SceneEntities? { steps.stage }

        var frame: Link.Frame { scene.frame }

        public var nodes: [String] { r.all(scene.top, .nodes).map(r.text) }

        var nodeCount: Int { r[scene.top, Line.nodes.count] }

        var firstNode: String? {
            let n = r[scene.top, Line.nodes.first]
            return n == 0 ? nil : r.text(n)
        }

        public var nextID: String { String(r[scene.top, Field.Step.nodeMade] + 1) }

        public var sceneS: Int { max(1, r[scene.top, Field.Step.s]) }

        public var tickMs: Int {
            let v = r[Records.root, Field.Frame.tickMs]
            return v > 0 ? v : clock.msPerTick
        }

        func place(_ id: String) -> Places.Place { r.place(node(id)) }
    }
}
