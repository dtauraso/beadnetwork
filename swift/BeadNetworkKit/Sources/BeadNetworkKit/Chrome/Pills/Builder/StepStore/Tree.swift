import Foundation

extension StepStore {
    public static let fileTreeOpen = "tree-open.bin"

    public struct StepRow: Sendable, Hashable {
        public var path: [Int]
        public var label: String
        public var depth: Int
        public var kids = 0
        public var open = false
        public var here = false
        public var shown = false
    }

    public static func labelAt(_ dir: URL, _ n: Int) -> String {
        if let name = Files.read(stepDir(dir, n).appending(path: fileStepName), as: String.self), !name.isEmpty {
            return "step \(n) · \(name)"
        }
        return "step \(n)"
    }

    static func rowAt(_ dir: URL, _ parent: [Int], _ n: Int, _ here: [Int]) -> StepRow {
        let p = parent + [n]
        var r = StepRow(path: p, label: labelAt(dir, n), depth: parent.count, shown: p == here)
        r.here = p.count <= here.count && Array(here.prefix(p.count)) == p
        r.kids = readStepNumbers(stepDir(dir, n)).count
        return r
    }

    public static func readTree(_ scene: URL, _ parent: [Int] = [], here: [Int]) -> [StepRow] {
        var out: [StepRow] = []
        let dir = pathDir(scene, parent)
        for n in readStepNumbers(dir) {
            var r = rowAt(dir, parent, n, here)
            r.open = r.here && !r.shown
            readIfExists(stepDir(dir, n).appending(path: fileTreeOpen), &r.open)
            r.open = r.open && r.kids > 0
            out.append(r)
            if r.open {
                out += readTree(scene, r.path, here: here)
            }
        }
        return out
    }

    static func findsIn(_ scene: URL, _ find: String, _ p: [Int]) -> Bool {
        if labelAt(pathDir(scene, Array(p.dropLast())), p[p.count - 1]).lowercased().contains(find) {
            return true
        }
        return readStepNumbers(pathDir(scene, p)).contains { findsIn(scene, find, p + [$0]) }
    }

    public static func findTree(_ scene: URL, _ find: String, _ parent: [Int] = [], here: [Int]) -> [StepRow] {
        let find = find.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var out: [StepRow] = []
        let dir = pathDir(scene, parent)
        for n in readStepNumbers(dir) {
            var r = rowAt(dir, parent, n, here)
            if !findsIn(scene, find, r.path) {
                continue
            }
            r.open = r.kids > 0
            out.append(r)
            out += findTree(scene, find, r.path, here: here)
        }
        return out
    }

    public static func moveAmounts(_ from: URL, _ to: URL) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: amountsDir(from).path) else { return }
        try fm.createDirectory(at: to, withIntermediateDirectories: true)
        try fm.moveItem(at: amountsDir(from), to: amountsDir(to))
    }
}
