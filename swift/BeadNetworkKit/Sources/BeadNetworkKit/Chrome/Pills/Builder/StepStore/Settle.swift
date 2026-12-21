import Foundation

extension StepStore {
    struct Move {
        var from: [Int]
        var to: [Int]
        var name: String
        var file: Package.AmountFile
    }
}

extension Builder.Model {
    func strandedMoves() -> [StepStore.Move] {
        let base = steps.base
        var out: [StepStore.Move] = []
        var claimed: Set<String> = []
        for p in StepStore.leaves(doc, base).map({ Array($0.dropFirst(base.count)) }) {
            guard let n = p.last, let s = doc.step(full(p)) else { continue }
            for (name, a) in s.amounts.sorted(by: { $0.key < $1.key }) {
                guard let l = links.first(where: { $0.from == a.from && $0.to == a.to }) else { continue }
                let to = Array(p.dropLast()) + [place(l)]
                let key = StepStore.pathKey(to) + "|" + name
                if to.last == n || claimed.contains(key) || !doc.numbers(full(to)).isEmpty || doc.step(full(to))?.amounts[name] != nil {
                    continue
                }
                claimed.insert(key)
                out.append(StepStore.Move(from: p, to: to, name: name, file: a))
            }
        }
        return out
    }

    func settlePairs() {
        let moves = strandedMoves()
        guard !moves.isEmpty else { return }
        scene.live.edit { d in
            for m in moves {
                let up = full(Array(m.to.dropLast()))
                for k in 1..<(m.to.last ?? 1) where d.kids(up)[k] == nil {
                    d.editKids(up) { $0[k] = Package.Step() }
                }
                d.edit(full(m.from)) { $0.amounts[m.name] = nil }
                d.edit(full(m.to)) { $0.amounts[m.name] = m.file }
            }
        }
        let added = Set(moves.map { StepStore.pathKey($0.to) }).sorted().map { "step " + $0 }
        refused = "moved \(moves.count) turn\(moves.count == 1 ? "" : "s") to the step that turns each pair: " + added.joined(separator: ", ")
    }
}
