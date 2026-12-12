import Foundation

extension Package {
    public static func nodeDir(_ base: URL, _ id: String) -> URL {
        base.appending(path: dirNodes, directoryHint: .isDirectory).appending(path: id, directoryHint: .isDirectory)
    }

    public static func stepDir(_ base: URL, _ n: Int) -> URL {
        base.appending(path: dirSteps, directoryHint: .isDirectory).appending(path: String(n), directoryHint: .isDirectory)
    }

    public static func stepDir(_ scene: URL, path: [Int]) -> URL {
        path.reduce(scene) { stepDir($0, $1) }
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

    public static func put<T: Encodable>(_ url: URL, _ v: T) throws {
        let data = try encode(v)
        if (try? Data(contentsOf: url)) == data {
            return
        }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    public static func writeNode(_ dir: URL, _ n: Node) throws {
        try put(dir.appending(path: fileNode), n.file)
        for (i, v) in n.sends.enumerated() {
            try put(dir.appending(path: dirSends).appending(path: json(String(i))), SendFile(value: v))
        }
        for (label, e) in n.edges {
            try put(dir.appending(path: dirEdges).appending(path: json(label)), e)
        }
        for (from, l) in n.links {
            try put(dir.appending(path: dirIn).appending(path: json(from)), l)
        }
    }

    public static func writeStep(_ dir: URL, _ s: Step) throws {
        try put(dir.appending(path: fileStep), s.file)
        for (id, n) in s.nodes {
            try writeNode(nodeDir(dir, id), n)
        }
        for a in s.amounts.values {
            try put(dir.appending(path: dirAmounts).appending(path: json(amountName(a))), a)
        }
        for (k, child) in s.steps {
            try writeStep(stepDir(dir, k), child)
        }
    }

    public static func write(_ scene: URL, _ doc: Doc) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: scene.path) {
            throw PackageError(description: "Package.write: \(scene.path) already exists, and a whole package is written only where none is")
        }
        try put(scene.appending(path: fileScene), doc.scene)
        for (id, n) in doc.nodes {
            try writeNode(nodeDir(scene, id), n)
        }
        for (k, s) in doc.steps {
            try writeStep(stepDir(scene, k), s)
        }
    }
}
