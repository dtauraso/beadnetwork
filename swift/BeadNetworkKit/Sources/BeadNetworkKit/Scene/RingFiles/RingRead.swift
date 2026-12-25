import Foundation

extension RingFiles {
    static func names(_ dir: URL) throws -> [String] {
        do {
            return try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { !$0.hasPrefix(".") }
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
    }

    static func jsonNames(_ dir: URL) throws -> [String] {
        try names(dir).filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }
    }

    static func get<T: Decodable>(_ url: URL, as: T.Type) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            throw FileError(description: "RingFiles.get: \(url.path) is not a \(T.self): \(error)")
        }
    }

    static func readNode(_ scene: URL, _ id: String) throws -> Node {
        let dir = nodeDir(scene, id), sends = dir.appending(path: dirSends)
        var n = Node(file: try get(nodeFile(scene, id), as: NodeFile.self))
        let count = try jsonNames(sends).count
        n.sends = try (0..<count).map { try get(sends.appending(path: "\($0).json"), as: SendFile.self).value }
        for label in try jsonNames(dir.appending(path: dirEdges)) {
            n.edges[label] = try get(edgeFile(scene, id, label), as: EdgeFile.self)
        }
        return n
    }

    static func read(_ scene: URL) throws -> Doc {
        var doc = Doc(scene: try get(sceneFile(scene), as: SceneFile.self))
        for id in try names(scene.appending(path: dirNodes)) {
            doc.nodes[id] = try readNode(scene, id)
        }
        return doc
    }

    public static func isRing(_ scene: URL) throws -> Bool {
        if FileManager.default.fileExists(atPath: scene.appending(path: Records.name).path) {
            return false
        }
        return try names(scene.appending(path: dirNodes)).contains {
            try get(nodeFile(scene, $0), as: NodeFile.self).kind != "PhiTheta"
        }
    }
}
