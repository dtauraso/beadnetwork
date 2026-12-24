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

    public static func readStep(_ dir: URL, nodes: Bool = true) throws -> Step {
        var s = Step(file: try get(dir.appending(path: fileStep), as: StepFile.self), nodes: nodes ? try readNodes(dir, holder: true) : [:])
        for name in try jsonNames(dir.appending(path: dirAmounts)) {
            let a = try get(dir.appending(path: dirAmounts).appending(path: json(name)), as: AmountFile.self)
            guard amountName(a) == name else {
                throw PackageError(description: "Package.readStep: \(dir.path)/\(dirAmounts)/\(name).json holds the amount \(amountName(a))")
            }
            s.amounts[name] = a
        }
        for k in try stepNumbers(dir) {
            s.steps[k] = try readStep(stepDir(dir, k), nodes: nodes)
        }
        return s
    }

    public static func read(_ scene: URL, nodes: Bool = true) throws -> Doc {
        var doc = Doc(scene: try get(scene.appending(path: fileScene), as: SceneFile.self), nodes: nodes ? try readNodes(scene) : [:])
        for k in try stepNumbers(scene) {
            doc.steps[k] = try readStep(stepDir(scene, k), nodes: nodes)
        }
        return doc
    }

    public static func open(_ scene: URL) throws -> Doc {
        let was = try read(scene)
        var doc = was
        doc.convertOld()
        try save(scene, was.root, doc.root)
        return doc
    }
}
