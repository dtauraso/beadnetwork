extension Line {
    static let loose = Line(item: 7, owner: 25)
}

enum Field {
    enum Frame {
        static let constantR = 32, rho = 33, phi = 34, theta = 35, tickMs = 36, tilt = 37
        static let sphere = 38, x = 39, y = 40, z = 41, radius = 42
    }

    enum Step {
        static let played = 32
        static let lock = 43, on = 46, both = 49, scale = 50, s = 51, fold = 52, open = 53, here = 54, number = 55, made = 56, nodeMade = 57
        static let names = 58, spelling = 59
    }

    enum Turn {
        static let has = 32, d = 33, inc = 36, applied = 39, seat = 53
    }

    enum Link {
        static let phi = 32, theta = 33, r = 34, s = 35, sites = 36
    }

    enum Site {
        static let owner = 32, key = 33, steps = 34
    }

    enum Node {
        static let has = 32, at = 33, ref = 36, hasRef = 39, outs = 52
    }
}

extension Records {
    func index(_ i: Int, _ w: Int) -> Package.Index { Package.Index(phi: self[i, w], theta: self[i, w + 1], r: self[i, w + 2]) }

    func setIndex(_ i: Int, _ w: Int, _ v: Package.Index) {
        self[i, w] = v.phi
        self[i, w + 1] = v.theta
        self[i, w + 2] = v.r
    }

    func from(_ link: Int) -> Int { self[link, Line.out.owner] }

    func to(_ link: Int) -> Int { self[link, Line.into.owner] }

    func up(_ step: Int) -> Int { self[step, Line.steps.owner] }

    func isLeaf(_ step: Int) -> Bool { self[step, Line.steps.first] == 0 }

    func number(_ step: Int) -> Int { self[step, Field.Step.number] }

    func giveNumber(_ s: Int) {
        let o = up(s), n = self[o, Field.Step.made] + 1
        self[o, Field.Step.made] = n
        self[s, Field.Step.number] = n
        spell(s)
    }

    func numberOnce() {
        if self[0, Word.numbered] == 0 {
            numberInner(Self.root)
            self[0, Word.numbered] = 1
        }
        if self[0, Word.numbered] == 1 {
            numberNodes(Self.root)
            each(Self.root, .steps, numberNodes)
            self[0, Word.numbered] = 2
        }
        if self[0, Word.numbered] == 2 {
            seatInner(Self.root)
            self[0, Word.numbered] = 3
        }
        if self[0, Word.numbered] == 3 {
            seatNodes(Self.root)
            each(Self.root, .steps, seatNodes)
            self[0, Word.numbered] = 4
        }
        if self[0, Word.numbered] == 4 {
            spellInner(Self.root)
            self[0, Word.numbered] = 5
        }
        if self[0, Word.numbered] == 5 {
            seatInner(Self.root)
            self[0, Word.numbered] = 6
        }
    }

    private func numberNodes(_ top: Int) {
        each(top, .nodes) { n in
            self[top, Field.Step.nodeMade] = max(self[top, Field.Step.nodeMade], Int(text(n)) ?? 0)
        }
    }

    private func numberInner(_ at: Int) {
        self[at, Field.Step.made] = 0
        each(at, .steps) { s in
            giveNumber(s)
            numberInner(s)
        }
    }

    func top(_ step: Int) -> Int {
        if self[Self.root, Line.nodes.first] != 0 {
            return Self.root
        }
        var at = step
        while at != Self.root && up(at) != Self.root {
            at = up(at)
        }
        return at
    }

    func place(_ n: Int) -> Places.Place {
        Places.Place(id: text(n),
                     polar: Links.PolarCounts(phi: self[real: n, Field.Node.at], theta: self[real: n, Field.Node.at + 1], r: self[real: n, Field.Node.at + 2]),
                     ref: Links.Ref(phi: self[n, Field.Node.ref], theta: self[n, Field.Node.ref + 1], s: self[n, Field.Node.ref + 2]))
    }

    func setPlace(_ n: Int, _ p: Places.Place) {
        self[n, Field.Node.has] = 1
        self[n, Field.Node.hasRef] = 1
        self[real: n, Field.Node.at] = p.polar.phi
        self[real: n, Field.Node.at + 1] = p.polar.theta
        self[real: n, Field.Node.at + 2] = p.polar.r
        self[n, Field.Node.ref] = p.ref.phi
        self[n, Field.Node.ref + 1] = p.ref.theta
        self[n, Field.Node.ref + 2] = p.ref.s
    }

    func link(_ l: Int) -> Link.Link {
        let d = index(l, Field.Link.phi)
        return Link.Link(from: text(from(l)), to: text(to(l)), delta: Link.Sum(phi: d.phi, theta: d.theta, r: d.r, s: self[l, Field.Link.s]))
    }

    func setDelta(_ l: Int, _ d: Link.Sum) {
        setIndex(l, Field.Link.phi, Package.Index(phi: d.phi, theta: d.theta, r: d.r))
        self[l, Field.Link.s] = d.s
    }

    func ref(_ link: Int) -> Package.LinkRef { Package.LinkRef(from: text(from(link)), to: text(to(link))) }

    func all(_ o: Int, _ l: Line) -> [Int] {
        var out: [Int] = []
        each(o, l) { out.append($0) }
        return out
    }

    func name(_ i: Int, _ s: String) throws {
        if !setText(i, s) {
            throw Failure(description: "Records.name: \"\(s)\" is longer than the \(Self.textMax) bytes a record holds")
        }
    }
}
