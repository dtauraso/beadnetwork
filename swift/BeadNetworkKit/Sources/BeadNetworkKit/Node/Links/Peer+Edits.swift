extension Links.Peer {
    mutating func setS(_ v: Int) {
        if v < 1 {
            return
        }
        changed.s = true
        if ref.s != v {
            ref.s = v
            changed.ref = true
        }
        if v == s {
            return
        }
        s = v
        for i in ins.indices {
            ins[i].setS(v)
            changed.link = true
        }
    }

    mutating func setRef(_ m: Links.SetRef) {
        if m.k == Axis.theta {
            ref.theta = m.v
        } else {
            ref.phi = m.v
        }
        changed.ref = true
    }

    mutating func connect(_ from: String) {
        if pairFrom(from) != nil || from == id {
            return
        }
        var l = Link.Link(from: from, to: id)
        l.setS(s)
        ins.append(l)
        keepSelected()
        changed.link = true
    }

    mutating func disconnect(_ from: String) {
        if pairFrom(from) == nil {
            return
        }
        ins.removeAll { $0.from == from }
        keepSelected()
        changed.link = true
    }

    mutating func choose(_ name: String) {
        if name == selected {
            return
        }
        if named(name) == nil {
            changed.refused = id + " has no pair in named " + name + ", so " + selected + " stays selected"
            return
        }
        selected = name
        changed.link = true
    }

    mutating func amount(_ m: Links.Amount) {
        guard let i = named(m.pair) else {
            return
        }
        let next = ins[i].delta.add(m.d)
        if next.r < 0 {
            let r = ins[i].dir().r
            let shown = r == r.rounded() ? String(Int(r)) : String(r)
            changed.refused = "\(m.pair) r: adding \(m.d.r >= 0 ? "+" : "")\(m.d.r) would take r below 0, so it stays at \(shown)"
            return
        }
        ins[i].delta = next
        follow = m.pair
        changed.link = true
        changed.moved = true
    }
}
