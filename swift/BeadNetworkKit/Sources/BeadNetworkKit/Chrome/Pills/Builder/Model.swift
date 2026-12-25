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
        var at: [String: Int]
        var named: [String: Int] = [:]
        var pairs: [Int: LivePair] = [:]
        var moving = 0
        var openLinks: Set<String> = []
        @ObservationIgnored var listening = false

        struct LivePair {
            let handle: Pairs.Handle
            let listener: Task<Void, Never>
        }

        public init(scene: Startup.Scene) {
            self.scene = scene
            steps = Builder.Steps(scene)
            let r = scene.records, ns = r.all(scene.top, .nodes)
            at = Dictionary(uniqueKeysWithValues: ns.map { (r.text($0), $0) })
            for n in ns {
                r.each(n, .out) { named[r.ref($0).name] = $0 }
            }
        }

        public func listenToPairs() {
            if listening {
                return
            }
            listening = true
            for (n, h) in scene.places {
                listen(n, h)
            }
            named.values.forEach(startPair)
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

        func place(_ id: String) -> Places.Place { r.place(at[id]!) }
    }
}
