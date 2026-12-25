extension Records {
    private static let slots = 64
    private static let slotBits = 6
    private static let shifts = [18, 12, 6, 0]
    private static let used = 32
    static let keys = 1 << (slotBits * shifts.count)

    private func slot(_ key: Int, _ shift: Int) -> Int { Self.slots + ((key >> shift) & (Self.slots - 1)) }

    func look(_ o: Int, _ w: Int, _ key: Int) -> Int {
        var at = self[o, w]
        for shift in Self.shifts where at != 0 {
            at = self[at, slot(key, shift)]
        }
        return at
    }

    func put(_ o: Int, _ w: Int, _ key: Int, _ v: Int) {
        if key < 0 || key >= Self.keys {
            preconditionFailure("Records.put: key \(key) is past the \(Self.keys) that \(Self.shifts.count) levels hold")
        }
        if self[o, w] == 0 {
            self[o, w] = make(.branch)
        }
        var at = self[o, w]
        for shift in Self.shifts {
            let i = slot(key, shift)
            if self[at, i] == 0 {
                self[at, i] = shift == 0 ? v : make(.branch)
                self[at, Self.used] += 1
            } else if shift == 0 {
                self[at, i] = v
            }
            at = self[at, i]
        }
    }

    func clear(_ o: Int, _ w: Int, _ key: Int) {
        if look(o, w, key) == 0 {
            return
        }
        var way = [self[o, w]]
        for shift in Self.shifts.dropLast() {
            way.append(self[way.last!, slot(key, shift)])
        }
        for (at, shift) in zip(way, Self.shifts).reversed() {
            self[at, slot(key, shift)] = 0
            self[at, Self.used] -= 1
            if self[at, Self.used] > 0 {
                return
            }
            free(at)
        }
        self[o, w] = 0
    }
}
