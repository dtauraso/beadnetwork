import Foundation

extension StepStore {
    public struct Edge: Sendable, Hashable {
        public var from: String
        public var to: String
    }

    static func name(_ e: Edge) -> String { e.from + "To" + e.to }

    static func amount(_ a: Package.AmountFile) -> Builder.Amount {
        Builder.Amount(d: Axis.Ints(phi: a.d.phi, theta: a.d.theta, r: a.d.r),
                       inc: Axis.Ints(phi: a.inc.phi, theta: a.inc.theta, r: a.inc.r))
    }

    static func file(_ e: Edge, _ a: Builder.Amount) -> Package.AmountFile {
        Package.AmountFile(from: e.from, to: e.to,
                           d: Package.Index(phi: a.d.phi, theta: a.d.theta, r: a.d.r),
                           inc: Package.Index(phi: a.inc.phi, theta: a.inc.theta, r: a.inc.r))
    }

    @MainActor static func amounts(_ s: StepNode?) -> [Edge: Builder.Amount] {
        var out: [Edge: Builder.Amount] = [:]
        for a in s?.amounts.values ?? [:].values {
            out[Edge(from: a.from, to: a.to)] = amount(a)
        }
        return out
    }

    @MainActor static func leaves(_ doc: StepNode, _ parent: [Int]) -> [[Int]] {
        var out: [[Int]] = []
        for n in doc.numbers(parent) {
            let p = parent + [n]
            let kids = leaves(doc, p)
            out += kids.isEmpty ? [p] : kids
        }
        return out
    }
}
