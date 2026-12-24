import Foundation

public enum Package {
    public static let ext = "scene"
    public static let fileScene = "scene.json"
    public static let fileNode = "node.json"
    public static let fileStep = "step.json"
    public static let dirNodes = "nodes"
    public static let dirSteps = "steps"
    public static let dirEdges = "edges"
    public static let dirSends = "sends"
    public static let dirIn = "in"
    public static let dirAmounts = "amounts"

    public struct Index: Codable, Sendable, Hashable {
        public var phi = 0
        public var theta = 0
        public var r = 0
    }

    public struct At: Codable, Sendable, Hashable {
        public var phi = 0.0
        public var theta = 0.0
        public var r = 0.0
    }

    public struct Ref: Codable, Sendable, Hashable {
        public var phi = 0
        public var theta = 0
        public var s = 0
    }

    public struct Sphere: Codable, Sendable, Hashable {
        public var x = 0.0
        public var y = 0.0
        public var z = 0.0
        public var radius = 0.0
    }

    public struct SceneFile: Codable, Sendable, Hashable {
        public var constantR = 0.0
        public var rho = 0.0
        public var maxIndexPhi = 0
        public var maxIndexTheta = 0
        public var tickMs: Int?
        public var tiltPoints: Int?
        public var sphere: Sphere?
    }

    public struct NodeFile: Codable, Sendable, Hashable {
        public var kind = ""
        public var index: Index?
        public var at: At?
        public var ref: Ref?
        public var selected: String?
        public var repeats: Bool?
        public var held: Int?
    }

    public struct SendFile: Codable, Sendable, Hashable {
        public var value = 0
    }

    public struct EdgeFile: Codable, Sendable, Hashable {
        public var target = ""
        public var kind = "chain"
        public var handle = ""
        public var targetPort = ""
        public var offset = Index()
    }

    public struct InFile: Codable, Sendable, Hashable {
        public var phi = 0
        public var theta = 0
        public var r = 0
        public var s = 0
        public var place: Int?
        public var next: [String]?
        public var followers: [LinkRef]? = []
    }

    public struct LinkRef: Codable, Sendable, Hashable {
        public var from: String
        public var to: String
    }

    public struct StepFile: Codable, Sendable, Hashable {
        public var name: String?
        public var locks = Index()
        public var lockOn = Lock()
        public var both = false
        public var playScale = 1
        public var s: Int?
        public var turns: [LinkRef]? = []
    }

    public struct Lock: Codable, Sendable, Hashable {
        public var phi = false
        public var theta = false
        public var r = false
    }

    public struct AmountFile: Codable, Sendable, Hashable {
        public var from = ""
        public var to = ""
        public var d = Index()
        public var inc = Index()
    }

    public struct Node: Sendable, Hashable {
        public var file = NodeFile()
        public var sends: [Int] = []
        public var edges: [String: EdgeFile] = [:]
        public var links: [String: InFile] = [:]
    }

    public struct Step: Sendable, Hashable {
        public var file = StepFile()
        public var nodes: [String: Node] = [:]
        public var amounts: [String: AmountFile] = [:]
        public var steps: [Int: Step] = [:]
    }

    public struct Doc: Sendable, Hashable {
        public var scene = SceneFile()
        public var nodes: [String: Node] = [:]
        public var steps: [Int: Step] = [:]
    }

    public struct PackageError: Error, CustomStringConvertible {
        public let description: String
    }
}
