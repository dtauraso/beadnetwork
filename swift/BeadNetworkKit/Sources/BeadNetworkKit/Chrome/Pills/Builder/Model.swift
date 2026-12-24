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
        var shown: [String] = []
        public var frame: Link.Frame
        public var s: Int
        public var tickMs: Int
        public var refused = ""
        public var amts: [String: [StepStore.Edge: Builder.Amount]] = [:]
        public var leaves: [[Int]] = []
        public var tree: [StepStore.StepRow] = []
        public var treeFind = ""
        public var open: Set<String> = []
        public var panelShown = false
        public var framePop = false
        public var tab = Builder.tabLinks
        public var netPick = Builder.netNodes
        public var netItem: [String: String] = [:]
        public var newNode = Builder.NewNode()
        public var tail: String?
        public var steps: Builder.Steps
        public var frameDraft: [String: Double] = [:]
        public var reload: Startup.Reload?
        var doc: Package.Doc
        var all: [String: Link.Link] = [:]
        public var folder: Builder.FolderRun?
        public var play: Builder.Play?
        public var now: Int64 = 0
        public internal(set) var pairs: [String: Pairs.Handle] = [:]
        public internal(set) var places: [String: Places.Place] = [:]
        var listening = false
        var holders: [String: [Int]] = [:]

        public init(scene: Startup.Scene) {
            self.scene = scene
            doc = scene.steps
            nodes = scene.ids
            frame = scene.seed.frame
            s = scene.seed.s
            tickMs = scene.seed.tickMs
            steps = Self.loadSteps(scene)
            for id in scene.ids {
                var r = scene.seed.refs[id] ?? Links.Ref()
                r.rescale(Link.shownS(scene.seed.s))
                places[id] = Places.Place(id: id, polar: scene.seed.polars[id]!, ref: r)
            }
            for h in scene.links {
                all[h.link.name] = h.link
                holders[h.link.name] = h.at
            }
            for l in all.values {
                for f in l.followers {
                    all[f.name]?.before = l.ref
                }
            }
            rereadSteps()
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

        func write(_ change: () throws -> Void) {
            do {
                try change()
            } catch {
                Package.log.fault("\(self.scene.path.path, privacy: .public): \(String(describing: error), privacy: .public)")
                refused = "not saved: \(error)"
            }
        }

        func changeSteps(_ change: (inout Package.Doc) -> Void) {
            let was = doc
            change(&doc)
            write { try Package.save(scene.path, was.root, doc.root) }
        }

        public var on: Bool { !nodes.isEmpty }

        public var sceneS: Int { max(1, s) }

        public func ref(_ id: String) -> Links.Ref { places[id]?.ref ?? Links.Ref() }

        public func polar(_ id: String) -> Links.PolarCounts { places[id]?.polar ?? Links.PolarCounts() }

        public var links: [Link.Link] { shown.compactMap { all[$0] } }

        public func link(_ from: String, _ to: String) -> Link.Link? {
            links.first { $0.from == from && $0.to == to }
        }

        public func linksTo(_ id: String) -> [Link.Link] { links.filter { $0.to == id } }
    }
}
