import Foundation

extension StepStore {
    public struct StepRow: Sendable, Hashable {
        public var path: [Int]
        public var label: String
        public var depth: Int
        public var kids = 0
        public var open = false
        public var here = false
        public var shown = false
    }

    public static func label(_ s: Package.Step?, _ n: Int) -> String {
        if let name = s?.file.name, !name.isEmpty {
            return "step \(n) · \(name)"
        }
        return "step \(n)"
    }

    static func rowAt(_ doc: Package.Doc, _ parent: [Int], _ n: Int, _ here: [Int]) -> StepRow {
        let p = parent + [n]
        let s = doc.step(p)
        var r = StepRow(path: p, label: label(s, n), depth: parent.count, shown: p == here)
        r.here = p.count <= here.count && Array(here.prefix(p.count)) == p
        r.kids = s?.steps.count ?? 0
        return r
    }

    public static func tree(_ doc: Package.Doc, _ folds: [String: Bool], _ parent: [Int] = [], here: [Int]) -> [StepRow] {
        var out: [StepRow] = []
        for n in doc.numbers(parent) {
            var r = rowAt(doc, parent, n, here)
            r.open = (folds[pathKey(r.path)] ?? (r.here && !r.shown)) && r.kids > 0
            out.append(r)
            if r.open {
                out += tree(doc, folds, r.path, here: here)
            }
        }
        return out
    }

    static func findsIn(_ doc: Package.Doc, _ find: String, _ p: [Int]) -> Bool {
        if label(doc.step(p), p[p.count - 1]).lowercased().contains(find) {
            return true
        }
        return doc.numbers(p).contains { findsIn(doc, find, p + [$0]) }
    }

    public static func findTree(_ doc: Package.Doc, _ find: String, _ parent: [Int] = [], here: [Int]) -> [StepRow] {
        let find = find.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var out: [StepRow] = []
        for n in doc.numbers(parent) {
            var r = rowAt(doc, parent, n, here)
            if !findsIn(doc, find, r.path) {
                continue
            }
            r.open = r.kids > 0
            out.append(r)
            out += findTree(doc, find, r.path, here: here)
        }
        return out
    }
}
