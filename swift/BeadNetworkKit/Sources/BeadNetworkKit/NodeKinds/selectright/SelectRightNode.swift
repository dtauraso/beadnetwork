import Foundation

struct SelectRightNode: Kind {
    static let ports: [(name: String, dir: NodeKind.Dir)] = [("FromLeft", .in), ("FromRight", .in), ("ToPassed", .out)]

    static let windowTicks = Int64(3000 / clock.msPerTick)
    static let fireDwellTicks = Int64(800 / clock.msPerTick)
    static let expectLeft = 0
    static let expectRight = 1

    var left: Int?
    var right: Int?
    var t0: Int64?
    var dwellStart: Int64?
    var started = false

    func show(_ ports: BeadAnimation.Ports) {
        ports.show(held: [left ?? NodeKind.noValue, right ?? NodeKind.noValue])
    }

    static func drainLatestReal(_ port: String, _ ports: inout BeadAnimation.Ports) -> Int? {
        var got: Int?
        while let v = ports.recv(port) {
            if v != NodeKind.noValue {
                got = v
            }
        }
        return got
    }

    mutating func step(_ now: Int64, _ ports: inout BeadAnimation.Ports) {
        if !started {
            started = true
            show(ports)
        }
        if let v = Self.drainLatestReal("FromLeft", &ports), left != v {
            left = v
            show(ports)
        }
        if let v = Self.drainLatestReal("FromRight", &ports), right != v {
            right = v
            show(ports)
        }
        if (left != nil || right != nil) && t0 == nil {
            t0 = now
        }
        let fired = tryFire(now, ports)
        if !fired, let t = t0, !(left != nil && right != nil), now - t > Self.windowTicks {
            left = nil
            right = nil
            t0 = nil
            show(ports)
        }
    }

    mutating func tryFire(_ now: Int64, _ ports: BeadAnimation.Ports) -> Bool {
        guard let l = left, let r = right else {
            return false
        }
        let d = dwellStart ?? now
        dwellStart = d
        if now - d < Self.fireDwellTicks {
            return false
        }
        let result = (l == Self.expectLeft && r == Self.expectRight) ? 1 : 0
        left = nil
        right = nil
        t0 = nil
        dwellStart = nil
        show(ports)
        ports.place("ToPassed", result)
        return true
    }
}
