import Foundation

extension Package {
    public typealias FileMap = [String: Data]

    public static func nodeDir(_ base: URL, _ id: String) -> URL {
        base.appending(path: dirNodes, directoryHint: .isDirectory).appending(path: id, directoryHint: .isDirectory)
    }

    public static func stepDir(_ base: URL, _ n: Int) -> URL {
        base.appending(path: dirSteps, directoryHint: .isDirectory).appending(path: String(n), directoryHint: .isDirectory)
    }

    public static func json(_ name: String) -> String { name + ".json" }

    public static func amountName(_ a: AmountFile) -> String { a.from + "To" + a.to }

    public static func encode<T: Encodable>(_ v: T) throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var d = try e.encode(v)
        d.append(0x0A)
        return d
    }

    static func add<T: Encodable>(_ out: inout FileMap, _ path: String, _ v: T) throws {
        out[path] = try encode(v)
    }

    static func nodeFiles(_ out: inout FileMap, _ dir: String, _ n: Node, holder: Bool) throws {
        if !holder || n.file != NodeFile() {
            try add(&out, dir + fileNode, n.file)
        }
        for (i, v) in n.sends.enumerated() {
            try add(&out, dir + dirSends + "/" + json(String(i)), SendFile(value: v))
        }
        for (label, e) in n.edges {
            try add(&out, dir + dirEdges + "/" + json(label), e)
        }
        for (from, l) in n.links {
            try add(&out, dir + dirIn + "/" + json(from), l)
        }
    }

    static func nodesFiles(_ out: inout FileMap, _ dir: String, _ nodes: [String: Node], holder: Bool = false) throws {
        for (id, n) in nodes {
            try nodeFiles(&out, dir + dirNodes + "/" + id + "/", n, holder: holder)
        }
    }

    static func stepFiles(_ out: inout FileMap, _ dir: String, _ s: Step) throws {
        try add(&out, dir + fileStep, s.file)
        try nodesFiles(&out, dir, s.nodes, holder: true)
        for a in s.amounts.values {
            try add(&out, dir + dirAmounts + "/" + json(amountName(a)), a)
        }
        for (k, child) in s.steps {
            try stepFiles(&out, dir + dirSteps + "/\(k)/", child)
        }
    }

    public static func files(_ doc: Doc) throws -> FileMap {
        var out: FileMap = [:]
        try add(&out, fileScene, doc.scene)
        try nodesFiles(&out, "", doc.nodes)
        for (k, s) in doc.steps {
            try stepFiles(&out, dirSteps + "/\(k)/", s)
        }
        return out
    }

    public static func write(_ scene: URL, _ doc: Doc) throws {
        if FileManager.default.fileExists(atPath: scene.path) {
            throw PackageError(description: "Package.write: \(scene.path) already exists, and a whole package is written only where none is")
        }
        _ = try save(scene, files(doc), was: nil)
    }
}
