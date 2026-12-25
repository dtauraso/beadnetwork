extension Records {
    func addTurn(_ step: Int, _ link: Int) -> Int {
        let t = make(.turn)
        append(t, .turns, to: step)
        append(t, .uses, to: link)
        seat(t)
        return t
    }

    func dropTurn(_ t: Int) {
        unseat(t)
        cut(t, .turns)
        cut(t, .loose)
        cut(t, .uses)
        free(t)
    }

    func moveTurn(_ t: Int, to step: Int) {
        cut(t, .loose)
        append(t, .turns, to: step)
        seat(t)
    }

    func addLink(_ a: Int, _ b: Int, home: Int, _ d: Package.Index, s: Int) -> Int {
        let l = make(.link)
        join(l, from: a, to: b)
        append(l, .held, to: home)
        setIndex(l, Field.Link.phi, d)
        self[l, Field.Link.s] = s
        return l
    }

    func dropLink(_ l: Int) {
        each(l, .uses, dropTurn)
        each(l, .followers) { cut($0, .followers) }
        unjoin(l)
        cut(l, .followers)
        cut(l, .held)
        free(l)
    }

    func dropNode(_ n: Int) {
        each(n, .out, dropLink)
        each(n, .into, dropLink)
        unseat(n)
        cut(n, .nodes)
        free(n)
    }

    func dropStep(_ s: Int) {
        while self[s, Line.steps.first] != 0 {
            dropStep(self[s, Line.steps.first])
        }
        while self[s, Line.turns.first] != 0 {
            dropTurn(self[s, Line.turns.first])
        }
        while self[s, Line.loose.first] != 0 {
            dropTurn(self[s, Line.loose.first])
        }
        while self[s, Line.held.first] != 0 {
            dropLink(self[s, Line.held.first])
        }
        while self[s, Line.nodes.first] != 0 {
            dropNode(self[s, Line.nodes.first])
        }
        unspell(s)
        cut(s, .steps)
        free(s)
    }

    func addStep(after b: Int) -> Int {
        let s = make(.step)
        self[s, Field.Step.scale] = 1
        join(s, .steps, to: self[b, Line.steps.owner], after: b)
        giveNumber(s)
        return s
    }

    func addInner(_ up: Int) -> Int {
        let s = make(.step)
        self[s, Field.Step.scale] = 1
        append(s, .steps, to: up)
        giveNumber(s)
        return s
    }

    func earlier(_ s: Int) -> Bool {
        let b = self[s, Line.steps.before]
        if b != 0 {
            join(b, .steps, to: self[b, Line.steps.owner], after: s)
        }
        return b != 0
    }

    func later(_ s: Int) -> Bool {
        let a = self[s, Line.steps.after]
        return a != 0 && earlier(a)
    }

    private func copyValues(_ i: Int, to c: Int) {
        for w in Self.values..<Field.Step.fold {
            self[c, w] = self[i, w]
        }
        _ = setText(c, text(i))
    }

    func lift(_ s: Int) {
        let o = up(s)
        join(s, .steps, to: up(o), after: o)
        copyValues(o, to: s)
        self[s, Field.Step.fold] = self[o, Field.Step.fold]
        self[s, Field.Step.number] = number(o)
        spell(s)
        each(s, .turns, seat)
        each(o, .loose) {
            append($0, .loose, to: s)
            seat($0)
        }
    }

    func copyStep(_ s: Int) -> Int {
        let c = addStep(after: s)
        var made: [Int: Int] = [:]
        fill(c, from: s, &made, inner: true)
        joinCopies(made)
        return c
    }

    func copyNetwork(_ s: Int) -> Int {
        let c = addStep(after: s)
        var made: [Int: Int] = [:]
        fill(c, from: s, &made, inner: false)
        let one = addInner(c)
        for (l, _) in self[c, Line.nodes.count] > Builder.Model.nodeCap ? [] : all(c, .held).map({ ($0, ref($0)) }).sorted(by: { ($0.1.from, $0.1.to) < ($1.1.from, $1.1.to) }) {
            _ = addTurn(one, l)
        }
        joinCopies(made)
        return c
    }

    private func fill(_ c: Int, from s: Int, _ made: inout [Int: Int], inner: Bool) {
        copyValues(s, to: c)
        spell(c)
        self[c, Field.Step.nodeMade] = self[s, Field.Step.nodeMade]
        for n in all(s, .nodes) {
            let m = make(.node)
            made[n] = m
            append(m, .nodes, to: c)
            copyValues(n, to: m)
            seatNode(m)
        }
        for l in all(s, .held) {
            guard let a = made[from(l)], let b = made[to(l)] else { continue }
            let m = addLink(a, b, home: c, index(l, Field.Link.phi), s: self[l, Field.Link.s])
            made[l] = m
        }
        for k in inner ? all(s, .steps) : [] {
            fill(addInner(c), from: k, &made, inner: true)
        }
        for t in all(s, .turns) {
            let l = self[t, Line.uses.owner]
            copyValues(t, to: addTurn(c, made[l] ?? l))
        }
    }

    private func joinCopies(_ made: [Int: Int]) {
        for l in made.keys.sorted() where kind(l) == .link {
            for f in all(l, .followers) {
                if let m = made[f] {
                    append(m, .followers, to: made[l]!)
                }
            }
        }
    }
}
