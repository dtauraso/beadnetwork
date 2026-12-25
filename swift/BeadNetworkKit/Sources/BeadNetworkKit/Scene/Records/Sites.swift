extension Line {
    static let kin = Line(item: 10, owner: 13)
}

extension Records {
    private static let slots = 64
    private static let slotBits = 6
    private static let shifts = [18, 12, 6, 0]
    private static let used = 32

    private func site(_ link: Int, _ key: Int) -> Int {
        var at = self[link, Field.Link.sites]
        for shift in Self.shifts where at != 0 {
            at = self[at, Self.slots + ((key >> shift) & (Self.slots - 1))]
        }
        return at
    }

    private func makeSite(_ link: Int, _ key: Int) -> Int {
        if key >> (Self.slotBits * Self.shifts.count) != 0 {
            preconditionFailure("Records.makeSite: key \(key) is past the \(Self.shifts.count) levels a link's sites have")
        }
        if self[link, Field.Link.sites] == 0 {
            self[link, Field.Link.sites] = make(.branch)
        }
        var at = self[link, Field.Link.sites]
        for shift in Self.shifts {
            let w = Self.slots + ((key >> shift) & (Self.slots - 1))
            if self[at, w] == 0 {
                let made = make(shift == 0 ? .site : .branch)
                self[at, w] = made
                self[at, Self.used] += 1
            }
            at = self[at, w]
        }
        self[at, Field.Site.link] = link
        self[at, Field.Site.key] = key
        return at
    }

    private func dropSite(_ s: Int) {
        let link = self[s, Field.Site.link], key = self[s, Field.Site.key]
        var way = [self[link, Field.Link.sites]]
        for shift in Self.shifts.dropLast() {
            way.append(self[way.last!, Self.slots + ((key >> shift) & (Self.slots - 1))])
        }
        free(s)
        for (at, shift) in zip(way, Self.shifts).reversed() {
            self[at, Self.slots + ((key >> shift) & (Self.slots - 1))] = 0
            self[at, Self.used] -= 1
            if self[at, Self.used] > 0 {
                return
            }
            free(at)
        }
        self[link, Field.Link.sites] = 0
    }

    func seat(_ t: Int) {
        unseat(t)
        let link = self[t, Line.uses.owner], step = self[t, Line.turns.owner], loose = self[t, Line.loose.owner]
        append(t, .kin, to: makeSite(link, step != 0 ? up(step) * 2 : loose * 2 + 1))
    }

    func unseat(_ t: Int) {
        let s = self[t, Line.kin.owner]
        if s != 0 {
            cut(t, .kin)
            if self[s, Line.kin.first] == 0 {
                dropSite(s)
            }
        }
    }

    func turn(_ link: Int, under up: Int) -> Int {
        let s = site(link, up * 2)
        return s == 0 ? 0 : self[s, Line.kin.first]
    }

    func looseTurn(_ link: Int, in step: Int) -> Int {
        let s = site(link, step * 2 + 1)
        return s == 0 ? 0 : self[s, Line.kin.first]
    }

    func moveStep(_ s: Int, to up: Int) {
        append(s, .steps, to: up)
        giveNumber(s)
        each(s, .turns, seat)
    }

    func seatInner(_ at: Int) {
        each(at, .turns, seat)
        each(at, .loose, seat)
        each(at, .steps, seatInner)
    }
}
