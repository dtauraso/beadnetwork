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
        public private(set) var nodes: [String]
        public var frame: Link.Frame
        public var s: Int
        public var tickMs: Int
        let steps: Builder.Steps
        var all: [String: Link.Link] = [:]
        public internal(set) var pairs: [String: Pairs.Handle] = [:]
        public internal(set) var places: [String: Places.Place] = [:]
        @ObservationIgnored weak var stage: SceneEntities?
        var listening = false

        public init(scene: Startup.Scene) {
            self.scene = scene
            nodes = scene.ids
            frame = scene.seed.frame
            s = scene.seed.s
            tickMs = scene.seed.tickMs
            steps = Builder.Steps(scene)
            for id in scene.ids {
                var r = scene.seed.refs[id] ?? Links.Ref()
                r.rescale(Link.shownS(scene.seed.s))
                places[id] = Places.Place(id: id, polar: scene.seed.polars[id]!, ref: r)
            }
            for h in scene.links {
                all[h.link.name] = h.link
            }
            for l in all.values {
                for f in l.followers {
                    all[f.name]?.before = l.ref
                }
            }
        }

        public func listenToPairs() {
            if listening {
                return
            }
            listening = true
            for h in scene.places.values {
                listen(h)
            }
            for l in all.values {
                startPair(l)
            }
        }

        public var on: Bool { !nodes.isEmpty }

        public var sceneS: Int { max(1, s) }

        public func ref(_ id: String) -> Links.Ref { places[id]?.ref ?? Links.Ref() }

        public func polar(_ id: String) -> Links.PolarCounts { places[id]?.polar ?? Links.PolarCounts() }

        public func link(_ from: String, _ to: String) -> Link.Link? {
            links.first { $0.from == from && $0.to == to }
        }

        public func linksTo(_ id: String) -> [Link.Link] { links.filter { $0.to == id } }
    }
}
