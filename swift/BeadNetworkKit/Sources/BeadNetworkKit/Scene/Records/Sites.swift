extension Line {
    static let kin = Line(item: 10, owner: 13)
}

extension Records {
    private func sites(_ o: Int) -> Int { kind(o) == .link ? Field.Link.sites : Field.Step.names }

    private func sit(_ i: Int, _ o: Int, _ key: Int) {
        var s = look(o, sites(o), key)
        if s == 0 {
            s = make(.site)
            self[s, Field.Site.owner] = o
            self[s, Field.Site.key] = key
            put(o, sites(o), key, s)
        }
        append(i, .kin, to: s)
    }

    func unseat(_ i: Int) {
        let s = self[i, Line.kin.owner]
        if s == 0 {
            return
        }
        cut(i, .kin)
        if self[i, Field.Turn.seat] != 0 {
            clear(s, Field.Site.steps, self[i, Field.Turn.seat])
            self[i, Field.Turn.seat] = 0
        }
        if self[s, Line.kin.first] == 0 {
            let o = self[s, Field.Site.owner]
            clear(o, sites(o), self[s, Field.Site.key])
            free(s)
        }
    }

    func seat(_ t: Int) {
        unseat(t)
        let link = self[t, Line.uses.owner], step = self[t, Line.turns.owner], loose = self[t, Line.loose.owner]
        sit(t, link, step != 0 ? up(step) * 2 : loose * 2 + 1)
        let s = self[t, Line.kin.owner]
        if step != 0 && self[s, Line.kin.first] != t {
            put(s, Field.Site.steps, step, t)
            self[t, Field.Turn.seat] = step
        }
    }

    private func firstTurn(_ link: Int, _ key: Int) -> Int {
        let s = look(link, Field.Link.sites, key)
        return s == 0 ? 0 : self[s, Line.kin.first]
    }

    func turn(_ link: Int, under up: Int) -> Int { firstTurn(link, up * 2) }

    func turn(_ link: Int, in step: Int) -> Int {
        let t = turn(link, under: up(step))
        return t == 0 || self[t, Line.turns.owner] == step ? t : look(self[t, Line.kin.owner], Field.Site.steps, step)
    }

    func looseTurn(_ link: Int, in step: Int) -> Int { firstTurn(link, step * 2 + 1) }

    func seatInner(_ at: Int) {
        each(at, .turns, seat)
        each(at, .loose, seat)
        each(at, .steps, seatInner)
    }

    private func nameKey(_ id: String) -> Int {
        if let n = Int(id), n >= 0, n < Self.keys {
            return n
        }
        return id.utf8.reduce(5381) { ($0 * 33 + Int($1)) % Self.keys }
    }

    func seatNode(_ n: Int) {
        unseat(n)
        sit(n, self[n, Line.nodes.owner], nameKey(text(n)))
    }

    func node(_ id: String, in top: Int) -> Int {
        let s = look(top, Field.Step.names, nameKey(id))
        var n = s == 0 ? 0 : self[s, Line.kin.first]
        while n != 0 && text(n) != id {
            n = self[n, Line.kin.after]
        }
        return n
    }

    func link(from a: Int, to b: Int) -> Int { look(a, Field.Node.outs, b) }

    func join(_ l: Int, from a: Int, to b: Int) {
        unjoin(l)
        append(l, .out, to: a)
        append(l, .into, to: b)
        put(a, Field.Node.outs, b, l)
    }

    func unjoin(_ l: Int) {
        let a = from(l), b = to(l)
        if a != 0 && link(from: a, to: b) == l {
            clear(a, Field.Node.outs, b)
        }
        cut(l, .out)
        cut(l, .into)
    }

    func seatNodes(_ top: Int) {
        each(top, .nodes) { n in
            seatNode(n)
            each(n, .out) { put(n, Field.Node.outs, to($0), $0) }
        }
    }
}
