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
        public private(set) var read: [String: Links.Node] = [:]
        public private(set) var links: [Link.Link] = []
        public private(set) var places: [String: Links.Place] = [:]
        public var frame: Link.Frame
        public var s: Int
        public var tickMs: Int
        public var refused = ""
        public var amts: [String: [StepStore.Edge: Builder.Amount]] = [:]
        public var leaves: [[Int]] = []
        public var tree: [StepStore.StepRow] = []
        public var treeFind = ""
        public var open: Set<String> = []
        public var framePop = false
        public var tab = Builder.tabLinks
        public var newNode = Builder.NewNode()
        public var steps: Builder.Steps
        public var frameDraft: [String: Double] = [:]
        public var reload: (@MainActor () -> Void)?
        public var folder: Builder.FolderRun?
        public var play: Builder.Play?
        public var now: Int64 = 0

        public init(scene: Startup.Scene) {
            self.scene = scene
            nodes = scene.ids
            frame = scene.seed.frame
            s = scene.seed.s
            tickMs = scene.seed.tickMs
            steps = Self.loadSteps(scene.path)
            rereadSteps()
        }

        public var on: Bool { !nodes.isEmpty }

        public var sceneS: Int { max(1, s) }

        public func node(_ id: String) -> Links.Node { read[id] ?? Links.Node() }

        public func link(_ from: String, _ to: String) -> Link.Link? {
            links.first { $0.from == from && $0.to == to }
        }

        public func linksTo(_ id: String) -> [Link.Link] { links.filter { $0.to == id } }

        public func refOf(_ id: String) -> Link.Turn { Links.refTurn(node(id).ref) }

        public func refresh() async {
            var got: [String: Links.Node] = [:]
            for id in nodes {
                guard let st = await scene.mesh.read(id) else {
                    continue
                }
                got[id] = st.node
                if !st.refused.isEmpty {
                    refused = st.refused
                }
            }
            read = got
            links = Store.sortLinks(await scene.pairs.read() ?? [])
            places = await scene.pairs.places() ?? [:]
        }
    }
}
