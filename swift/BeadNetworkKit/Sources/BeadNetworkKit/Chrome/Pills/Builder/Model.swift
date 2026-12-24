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
        public internal(set) var refs: [String: Links.Ref] = [:]
        public internal(set) var links: [Link.Link] = []
        public internal(set) var polars: [String: Links.PolarCounts] = [:]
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
        @ObservationIgnored var refreshing = false
        @ObservationIgnored var refreshAgain = false

        public init(scene: Startup.Scene) {
            self.scene = scene
            doc = scene.steps
            nodes = scene.ids
            frame = scene.seed.frame
            s = scene.seed.s
            tickMs = scene.seed.tickMs
            steps = Self.loadSteps(scene)
            polars = scene.seed.polars
            for id in scene.ids {
                var r = scene.seed.refs[id] ?? Links.Ref()
                r.rescale(Link.shownS(scene.seed.s))
                refs[id] = r
            }
            for h in scene.links {
                all[h.link.name] = h.link
                holders[h.link.name] = h.at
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
            requestRefresh()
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

        public func ref(_ id: String) -> Links.Ref { refs[id] ?? Links.Ref() }

        public func link(_ from: String, _ to: String) -> Link.Link? {
            links.first { $0.from == from && $0.to == to }
        }

        public func linksTo(_ id: String) -> [Link.Link] { links.filter { $0.to == id } }
    }
}
