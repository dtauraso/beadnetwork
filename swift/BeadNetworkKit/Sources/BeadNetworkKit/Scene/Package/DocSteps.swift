import Foundation

extension Package.Step {
    mutating func edit(_ p: ArraySlice<Int>, _ change: (inout Package.Step) -> Void) {
        guard let k = p.first else {
            change(&self)
            return
        }
        var c = steps[k] ?? Package.Step()
        steps[k] = nil
        c.edit(p.dropFirst(), change)
        steps[k] = c
    }
}

extension Package.Doc {
    public func step(_ p: [Int]) -> Package.Step? {
        guard let k = p.first, var s = steps[k] else { return nil }
        for n in p.dropFirst() {
            guard let c = s.steps[n] else { return nil }
            s = c
        }
        return s
    }

    public func kids(_ p: [Int]) -> [Int: Package.Step] { p.isEmpty ? steps : step(p)?.steps ?? [:] }

    public func numbers(_ p: [Int]) -> [Int] { kids(p).keys.sorted() }

    public mutating func edit(_ p: [Int], _ change: (inout Package.Step) -> Void) {
        guard let k = p.first else { return }
        var s = steps[k] ?? Package.Step()
        steps[k] = nil
        s.edit(p.dropFirst(), change)
        steps[k] = s
    }

    public func nodes(at p: [Int]) -> [String: Package.Node] { p.isEmpty ? nodes : step(p)?.nodes ?? [:] }

    mutating func editNodes(at p: [Int], _ change: (inout [String: Package.Node]) -> Void) {
        if p.isEmpty {
            change(&nodes)
        } else if step(p) != nil {
            edit(p) { change(&$0.nodes) }
        }
    }

    public func nodes(_ top: Int) -> [String: Package.Node] { top == 0 ? nodes : steps[top]?.nodes ?? [:] }

    func pathsBelow(_ p: [Int]) -> [[Int]] {
        numbers(p).flatMap { n in [p + [n]] + pathsBelow(p + [n]) }
    }

    func world(_ base: [Int]) -> [[Int]] { [base] + pathsBelow(base) }
}
