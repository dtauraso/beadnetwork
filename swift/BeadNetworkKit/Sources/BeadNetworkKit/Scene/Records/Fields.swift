extension Line {
    static let loose = Line(item: 7, owner: 25)
}

enum Field {
    enum Frame {
        static let constantR = 32, rho = 33, phi = 34, theta = 35, tickMs = 36, tilt = 37
        static let sphere = 38, x = 39, y = 40, z = 41, radius = 42
    }

    enum Step {
        static let lock = 43, on = 46, both = 49, scale = 50, s = 51, fold = 52
    }

    enum Turn {
        static let has = 32, d = 33, inc = 36
    }

    enum Link {
        static let phi = 32, theta = 33, r = 34, s = 35
    }

    enum Node {
        static let has = 32, at = 33, ref = 36, hasRef = 39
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
