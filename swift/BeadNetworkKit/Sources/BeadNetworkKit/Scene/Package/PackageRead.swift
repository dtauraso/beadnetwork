import Foundation

extension Package {
    static func names(_ dir: URL) throws -> [String] {
        do {
            return try FileManager.default.contentsOfDirectory(atPath: dir.path)
                .filter { !$0.hasPrefix(".") }
                .sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
    }

    static func jsonNames(_ dir: URL) throws -> [String] {
        try names(dir).filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }
    }

    public static func get<T: Decodable>(_ url: URL, as: T.Type) throws -> T {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw PackageError(description: "Package.get: \(url.path): \(error.localizedDescription)")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw PackageError(description: "Package.get: \(url.path) is not a \(T.self): \(error)")
        }
    }

    public static func readNode(_ dir: URL, holder: Bool = false) throws -> Node {
        let file = dir.appending(path: fileNode)
        let only = holder && !FileManager.default.fileExists(atPath: file.path)
        var n = Node(file: only ? NodeFile() : try get(file, as: NodeFile.self))
        let sends = try jsonNames(dir.appending(path: dirSends)).map { name -> (Int, Int) in
            guard let i = Int(name), i >= 0 else {
                throw PackageError(description: "Package.readNode: \(dir.path)/\(dirSends)/\(name).json is not named by its place in the list")
            }
            return (i, try get(dir.appending(path: dirSends).appending(path: json(name)), as: SendFile.self).value)
        }.sorted { $0.0 < $1.0 }
        for (k, (i, _)) in sends.enumerated() where i != k {
            throw PackageError(description: "Package.readNode: \(dir.path)/\(dirSends) has no \(k).json before \(i).json")
        }
        n.sends = sends.map(\.1)
        for label in try jsonNames(dir.appending(path: dirEdges)) {
            n.edges[label] = try get(dir.appending(path: dirEdges).appending(path: json(label)), as: EdgeFile.self)
        }
        for from in try jsonNames(dir.appending(path: dirIn)) {
            n.links[from] = try get(dir.appending(path: dirIn).appending(path: json(from)), as: InFile.self)
        }
        return n
    }

    static func readNodes(_ base: URL, holder: Bool = false) throws -> [String: Node] {
        var out: [String: Node] = [:]
        for id in try names(base.appending(path: dirNodes)) {
            out[id] = try readNode(nodeDir(base, id), holder: holder)
        }
        return out
    }

    static func stepNumbers(_ base: URL) throws -> [Int] {
        try names(base.appending(path: dirSteps)).map { name in
            guard let k = Int(name), k > 0 else {
                throw PackageError(description: "Package.stepNumbers: \(base.path)/\(dirSteps)/\(name) is not a step number")
            }
            return k
        }.sorted()
    }

    public static func readStep(_ dir: URL) throws -> Step {
        var s = Step(file: try get(dir.appending(path: fileStep), as: StepFile.self), nodes: try readNodes(dir, holder: true))
        for name in try jsonNames(dir.appending(path: dirAmounts)) {
            let a = try get(dir.appending(path: dirAmounts).appending(path: json(name)), as: AmountFile.self)
            guard amountName(a) == name else {
                throw PackageError(description: "Package.readStep: \(dir.path)/\(dirAmounts)/\(name).json holds the amount \(amountName(a))")
            }
            s.amounts[name] = a
        }
        for k in try stepNumbers(dir) {
            s.steps[k] = try readStep(stepDir(dir, k))
        }
        return s
    }

    public static func read(_ scene: URL) throws -> Doc {
        var doc = Doc(scene: try get(scene.appending(path: fileScene), as: SceneFile.self), nodes: try readNodes(scene))
        for k in try stepNumbers(scene) {
            doc.steps[k] = try readStep(stepDir(scene, k))
        }
        return doc
    }
}
