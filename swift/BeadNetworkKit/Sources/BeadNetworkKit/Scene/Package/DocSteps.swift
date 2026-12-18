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

    public mutating func editKids(_ p: [Int], _ change: (inout [Int: Package.Step]) -> Void) {
        if p.isEmpty {
            change(&steps)
        } else {
            edit(p) { change(&$0.steps) }
        }
    }

    public func nodes(at p: [Int]) -> [String: Package.Node] { p.isEmpty ? nodes : step(p)?.nodes ?? [:] }

    public mutating func editNodes(at p: [Int], _ change: (inout [String: Package.Node]) -> Void) {
        if p.isEmpty {
            change(&nodes)
        } else if step(p) != nil {
            edit(p) { change(&$0.nodes) }
        }
    }

    public func nodes(_ top: Int) -> [String: Package.Node] { top == 0 ? nodes : steps[top]?.nodes ?? [:] }

    public mutating func editNodes(_ top: Int, _ change: (inout [String: Package.Node]) -> Void) {
        if top == 0 {
            change(&nodes)
        } else if steps[top] != nil {
            edit([top]) { change(&$0.nodes) }
        }
    }
}

extension Package {
    public static func shift(_ kids: inout [Int: Step], after: Int, by: Int) {
        let later = kids.filter { $0.key > after }
        for k in later.keys {
            kids[k] = nil
        }
        for (k, s) in later {
            kids[k + by] = s
        }
    }

    public static func swap(_ kids: inout [Int: Step], _ a: Int, _ b: Int) {
        let sa = kids[a], sb = kids[b]
        kids[a] = sb
        kids[b] = sa
    }

    public static func moved(_ k: Int, from: Int, to: Int) -> Int {
        if k == from {
            return to
        }
        if from < to && k > from && k <= to {
            return k - 1
        }
        if to < from && k >= to && k < from {
            return k + 1
        }
        return k
    }

    public static func move(_ kids: inout [Int: Step], from: Int, to: Int) {
        let was = kids
        kids = [:]
        for (k, s) in was {
            kids[moved(k, from: from, to: to)] = s
        }
    }
}
