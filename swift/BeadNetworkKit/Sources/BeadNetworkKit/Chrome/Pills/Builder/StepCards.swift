extension StepStore.Step {
    func way(_ k: String) -> Int { lockAll[k] }

    func isOn(_ k: String) -> Bool {
        switch k {
        case Axis.theta: on.theta
        case Axis.r: on.r
        default: on.phi
        }
    }

    mutating func set(_ k: String, way: Int, on o: Bool) {
        lockAll[k] = way
        switch k {
        case Axis.theta: on.theta = o
        case Axis.r: on.r = o
        default: on.phi = o
        }
    }

    func glyph(_ k: String) -> String { isOn(k) ? way(k) < 0 ? "↓" : "↑" : "·" }
}

extension Records {
    func cycleLock(_ s: Int, _ k: String) {
        var h = head(s)
        if !h.isOn(k) {
            h.set(k, way: 1, on: true)
        } else if h.way(k) > 0 {
            h.set(k, way: -1, on: true)
        } else {
            h.set(k, way: 1, on: false)
        }
        h.both = h.both && !h.isOn(k)
        setHead(s, h)
    }

    func scaleBy(_ s: Int, _ sign: Int) {
        var h = head(s)
        h.scale = max(1, h.playScale + sign)
        setHead(s, h)
    }
}
