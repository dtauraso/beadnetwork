import Foundation

public enum RingFiles {
    static let dirNodes = "nodes"
    static let dirEdges = "edges"
    static let dirSends = "sends"

    struct Index: Codable, Sendable, Hashable {
        var phi = 0
        var theta = 0
        var r = 0
    }

    struct Sphere: Codable, Sendable, Hashable {
        var x = 0.0
        var y = 0.0
        var z = 0.0
        var radius = 0.0
    }

    struct SceneFile: Codable, Sendable, Hashable {
        var constantR = 0.0
        var rho = 0.0
        var maxIndexPhi = 0
        var maxIndexTheta = 0
        var tickMs: Int?
        var tiltPoints: Int?
        var sphere: Sphere?

        func constants() throws -> polarindex.SceneConstants {
            if constantR == 0 || maxIndexPhi <= 0 || maxIndexTheta <= 0 {
                throw FileError(description: "scene.json: constantR is zero, or maxIndexPhi/maxIndexTheta is not a positive step count")
            }
            return polarindex.SceneConstants(constantR: constantR, maxIndexPhi: maxIndexPhi, maxIndexTheta: maxIndexTheta)
        }
    }

    struct NodeFile: Codable, Sendable, Hashable {
        var kind = ""
        var index: Index?
        var repeats: Bool?
        var held: Int?
    }

    struct SendFile: Codable, Sendable, Hashable {
        var value = 0
    }

    struct EdgeFile: Codable, Sendable, Hashable {
        var target = ""
        var kind = "chain"
        var handle = ""
        var targetPort = ""
        var offset = Index()
    }

    struct Node: Sendable, Hashable {
        var file = NodeFile()
        var sends: [Int] = []
        var edges: [String: EdgeFile] = [:]
    }

    struct Doc: Sendable, Hashable {
        var scene = SceneFile()
        var nodes: [String: Node] = [:]
    }

    struct FileError: Error, CustomStringConvertible {
        let description: String
    }

    static func sceneFile(_ scene: URL) -> URL { scene.appending(path: "scene.json") }

    static func nodeDir(_ scene: URL, _ id: String) -> URL {
        scene.appending(path: dirNodes, directoryHint: .isDirectory).appending(path: id, directoryHint: .isDirectory)
    }

    static func nodeFile(_ scene: URL, _ id: String) -> URL { nodeDir(scene, id).appending(path: "node.json") }

    static func edgeFile(_ scene: URL, _ id: String, _ label: String) -> URL {
        nodeDir(scene, id).appending(path: dirEdges).appending(path: label + ".json")
    }
}
