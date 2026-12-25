import Foundation

extension Line {
    static let words = Line(item: 5, owner: 28)
}

extension Records {
    private enum Entry {
        static let up = 0, forkUp = 1, left = 2, right = 3, bit = 4, at = 5
        static let words = 8, slots = 16
    }

    private subscript(entry e: Int, _ w: Int) -> Int {
        get { self[e / Entry.slots, e % Entry.slots * Entry.words + w] }
        set { self[e / Entry.slots, e % Entry.slots * Entry.words + w] = newValue }
    }

    func label(_ s: Int) -> String {
        let name = text(s), n = number(s)
        return name.isEmpty ? "step \(n)" : "step \(n) · \(name)"
    }

    static func folded(_ t: String) -> [UInt8] {
        t.precomposedStringWithCanonicalMapping.lowercased().utf8.filter { $0 != 0 }
    }

    private func spelled(_ e: Int) -> Int { self[e / Entry.slots, Line.words.owner] }

    private func key(_ e: Int) -> [UInt8] {
        let id = withUnsafeBytes(of: e.bigEndian) { Array($0) }
        return Self.folded(label(spelled(e))).dropFirst(self[entry: e, Entry.at] - 1) + [0] + id
    }

    private func side(_ k: [UInt8], _ d: Int) -> Int {
        d / 8 < k.count && (k[d / 8] >> (7 - d % 8)) & 1 == 1 ? Entry.right : Entry.left
    }

    private func hang(_ c: Int, _ p: Int) { self[entry: abs(c), c < 0 ? Entry.forkUp : Entry.up] = p }

    private func swap(_ old: Int, _ new: Int, under p: Int) {
        if p == 0 {
            self[Self.root, Field.Step.spelling] = new
        } else {
            self[entry: p, self[entry: p, Entry.left] == old ? Entry.left : Entry.right] = new
        }
        if new != 0 {
            hang(new, p)
        }
    }

    private func walk(_ k: [UInt8], while on: (Int) -> Bool) -> Int {
        var c = self[Self.root, Field.Step.spelling]
        while c < 0 && on(self[entry: -c, Entry.bit] - 1) {
            c = self[entry: -c, side(k, self[entry: -c, Entry.bit] - 1)]
        }
        return c
    }

    private func enter(_ e: Int) {
        let k = key(e), near = walk(k) { _ in true }
        if near == 0 {
            swap(0, e, under: 0)
            return
        }
        let other = key(near)
        var i = 0
        while i < k.count && i < other.count && k[i] == other[i] {
            i += 1
        }
        let a = i < k.count ? k[i] : 0, b = i < other.count ? other[i] : 0
        if a == b {
            preconditionFailure("Records.enter: entries \(e) and \(near) spell the same key — one was entered twice")
        }
        let d = i * 8 + (a ^ b).leadingZeroBitCount, at = walk(k) { $0 < d }
        swap(at, -e, under: self[entry: abs(at), at < 0 ? Entry.forkUp : Entry.up])
        let mine = side(k, d)
        self[entry: e, Entry.bit] = d + 1
        self[entry: e, mine] = e
        self[entry: e, mine == Entry.left ? Entry.right : Entry.left] = at
        hang(e, e)
        hang(at, e)
    }

    private func leave(_ e: Int) {
        let p = self[entry: e, Entry.up]
        if p == 0 {
            swap(e, 0, under: 0)
            return
        }
        let beside = self[entry: p, self[entry: p, Entry.left] == e ? Entry.right : Entry.left]
        swap(-p, beside, under: self[entry: p, Entry.forkUp])
        self[entry: p, Entry.bit] = 0
        if p != e && self[entry: e, Entry.bit] != 0 {
            for w in [Entry.left, Entry.right, Entry.bit] {
                self[entry: p, w] = self[entry: e, w]
            }
            swap(-e, -p, under: self[entry: e, Entry.forkUp])
            hang(self[entry: p, Entry.left], p)
            hang(self[entry: p, Entry.right], p)
        }
    }

    private func entries(_ s: Int, _ body: (Int) -> Void) {
        each(s, .words) { c in
            for e in c * Entry.slots + 1..<(c + 1) * Entry.slots where self[entry: e, Entry.at] != 0 {
                body(e)
            }
        }
    }

    func unspell(_ s: Int) {
        entries(s, leave)
        each(s, .words) {
            cut($0, .words)
            free($0)
        }
    }

    func spell(_ s: Int) {
        unspell(s)
        var e = 0
        for (i, b) in Self.folded(label(s)).enumerated() where b & 0xC0 != 0x80 {
            e += 1
            if e % Entry.slots <= 1 {
                let c = make(.word)
                append(c, .words, to: s)
                e = c * Entry.slots + 1
            }
            self[entry: e, Entry.at] = i + 1
            enter(e)
        }
    }

    func spellInner(_ at: Int) {
        each(at, .steps) { s in
            spell(s)
            spellInner(s)
        }
    }

    func rename(_ s: Int, _ name: String) -> Bool {
        let fits = setText(s, name)
        if fits {
            spell(s)
        }
        return fits
    }

    private func beside(_ e: Int, _ on: Bool) -> Int {
        let near = on ? Entry.left : Entry.right, far = on ? Entry.right : Entry.left
        var c = e, p = self[entry: e, Entry.up]
        while p != 0 && self[entry: p, near] != c {
            c = -p
            p = self[entry: p, Entry.forkUp]
        }
        return p == 0 ? 0 : end(self[entry: p, far], near)
    }

    private func end(_ at: Int, _ way: Int) -> Int {
        var c = at
        while c < 0 {
            c = self[entry: -c, way]
        }
        return c
    }

    func hits(_ q: [UInt8], from s: Int, _ n: Int, on: Bool = true) -> [Int] {
        var out: [Int] = [], e = s == 0 ? 0 : hit(q, s)
        if e == 0 {
            e = end(walk(q) { $0 < q.count * 8 }, Entry.left)
        }
        while e != 0 && out.count < n {
            let at = self[entry: e, Entry.at] - 1, k = Self.folded(label(spelled(e)))
            if !k.dropFirst(at).starts(with: q) {
                break
            }
            if Self.place(of: q, in: k) == at {
                out.append(spelled(e))
            }
            e = beside(e, on)
        }
        return out
    }

    private func hit(_ q: [UInt8], _ s: Int) -> Int {
        guard kind(s) == .step, let at = Self.place(of: q, in: Self.folded(label(s))) else { return 0 }
        var out = 0
        entries(s) { out = self[entry: $0, Entry.at] == at + 1 ? $0 : out }
        return out
    }

    private static func place(of q: [UInt8], in k: [UInt8]) -> Int? {
        q.count > k.count ? nil : (0...k.count - q.count).first { k[$0...].starts(with: q) }
    }
}
