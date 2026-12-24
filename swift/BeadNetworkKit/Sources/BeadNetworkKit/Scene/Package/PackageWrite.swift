import Foundation

extension Package {
    public static func nodeDir(_ base: URL, _ id: String) -> URL {
        base.appending(path: dirNodes, directoryHint: .isDirectory).appending(path: id, directoryHint: .isDirectory)
    }

    public static func stepDir(_ base: URL, _ n: Int) -> URL {
        base.appending(path: dirSteps, directoryHint: .isDirectory).appending(path: String(n), directoryHint: .isDirectory)
    }

    static func dir(_ scene: URL, _ p: [Int]) -> URL { p.reduce(scene, stepDir) }

    static func nodeFile(_ base: URL, _ id: String) -> URL { nodeDir(base, id).appending(path: fileNode) }

    static func linkFile(_ base: URL, _ from: String, _ to: String) -> URL {
        nodeDir(base, to).appending(path: dirIn).appending(path: json(from))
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

    static func put(_ url: URL, _ data: Data) throws {
        for _ in 0..<3 where (try? data.write(to: url, options: .atomic)) == nil {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        if try Data(contentsOf: url) != data {
            throw PackageError(description: "Package.put: \(url.path) does not hold what was written to it")
        }
    }

    static func put<T: Encodable>(_ url: URL, _ v: T?) throws {
        if let v {
            try put(url, encode(v))
        } else {
            try remove(url)
        }
    }

    static func remove(_ url: URL) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: url.path) {
            try fm.removeItem(at: url)
        }
        var dir = url.deletingLastPathComponent()
        while dir.pathExtension != ext, rmdir(dir.path) == 0 || errno == ENOENT {
            dir = dir.deletingLastPathComponent()
        }
    }

    static func save(_ dir: URL, _ was: Step?, _ now: Step?) throws {
        if was == now {
            return
        }
        if was?.file != now?.file {
            try put(dir.appending(path: fileStep), now?.file)
        }
        let a = was?.amounts ?? [:], b = now?.amounts ?? [:]
        for name in Set(a.keys).union(b.keys) where a[name] != b[name] {
            try put(dir.appending(path: dirAmounts).appending(path: json(name)), b[name])
        }
        for (to, n) in now?.nodes ?? [:] {
            for (from, l) in n.links where was?.nodes[to]?.links[from] != l {
                try put(linkFile(dir, from, to), l)
            }
        }
        for k in Set(was?.steps.keys ?? [:].keys).union(now?.steps.keys ?? [:].keys) {
            try save(stepDir(dir, k), was?.steps[k], now?.steps[k])
        }
    }

    static func editScene(_ scene: URL, _ change: (inout SceneFile) -> Void) throws {
        let url = scene.appending(path: fileScene)
        var f = try get(url, as: SceneFile.self)
        change(&f)
        try put(url, f)
    }

    static func renumber(_ base: URL, _ map: (Int) -> Int?) throws {
        let fm = FileManager.default
        var moving: [(URL, URL)] = []
        for k in try stepNumbers(base) where map(k) != k {
            let at = stepDir(base, k)
            if let to = map(k) {
                let aside = base.appending(path: dirSteps).appending(path: ".moving-\(k)", directoryHint: .isDirectory)
                try fm.moveItem(at: at, to: aside)
                moving.append((aside, stepDir(base, to)))
            } else {
                try fm.removeItem(at: at)
            }
        }
        for (from, to) in moving {
            try fm.moveItem(at: from, to: to)
        }
    }

    static func copyStep(_ base: URL, _ k: Int, to: Int, inner: Bool) throws {
        let new = stepDir(base, to)
        try FileManager.default.copyItem(at: stepDir(base, k), to: new)
        if !inner {
            if !(try stepNumbers(new)).isEmpty {
                try remove(new.appending(path: dirSteps))
            }
            try put(stepDir(new, 1).appending(path: fileStep), StepFile(turns: refs(try readNodes(new, holder: true))))
        }
    }

    static func removeNode(_ base: URL, _ id: String) throws {
        try remove(nodeDir(base, id))
        for k in try stepNumbers(base) {
            try removeNode(stepDir(base, k), id)
        }
    }
}
