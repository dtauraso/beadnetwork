struct Line: Sendable, Hashable {
    let owner: Int
    let before: Int
    let after: Int
    let first: Int
    let last: Int
    let count: Int

    init(item: Int, owner o: Int) {
        owner = item
        before = item + 1
        after = item + 2
        first = o
        last = o + 1
        count = o + 2
    }

    static let steps = Line(item: 1, owner: 13)
    static let turns = Line(item: 1, owner: 16)
    static let held = Line(item: 4, owner: 19)
    static let nodes = Line(item: 1, owner: 22)
    static let followers = Line(item: 1, owner: 13)
    static let uses = Line(item: 4, owner: 16)
    static let out = Line(item: 7, owner: 13)
    static let into = Line(item: 10, owner: 16)
}

extension Records {
    func join(_ i: Int, _ l: Line, to o: Int, after b: Int) {
        cut(i, l)
        let a = b == 0 ? self[o, l.first] : self[b, l.after]
        self[i, l.owner] = o
        self[i, l.before] = b
        self[i, l.after] = a
        self[a == 0 ? o : a, a == 0 ? l.last : l.before] = i
        self[b == 0 ? o : b, b == 0 ? l.first : l.after] = i
        self[o, l.count] += 1
    }

    func append(_ i: Int, _ l: Line, to o: Int) {
        cut(i, l)
        join(i, l, to: o, after: self[o, l.last])
    }

    func cut(_ i: Int, _ l: Line) {
        let o = self[i, l.owner]
        if o == 0 {
            return
        }
        let b = self[i, l.before], a = self[i, l.after]
        self[b == 0 ? o : b, b == 0 ? l.first : l.after] = a
        self[a == 0 ? o : a, a == 0 ? l.last : l.before] = b
        self[o, l.count] -= 1
        self[i, l.owner] = 0
        self[i, l.before] = 0
        self[i, l.after] = 0
    }

    func each(_ o: Int, _ l: Line, _ body: (Int) -> Void) {
        var i = self[o, l.first]
        while i != 0 {
            let a = self[i, l.after]
            body(i)
            i = a
        }
    }
}
