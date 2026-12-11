import Foundation

struct PulseNode: Kind {
    static let ports: [(name: String, dir: NodeKind.Dir)] = [("In", .in), ("Out", .out), ("OutFanout", .out)]

    struct HeldDriver: Sendable {
        let port: String
        var cur = NodeKind.noValue
        var started = false
        var lastPlace: Int64 = 0

        static func period(_ steps: Int) -> Int64? {
            if steps <= 0 {
                return nil
            }
            return max(Int64(Double(steps) * Double(lattice.pulsesPerSlot) + 0.999999), 1)
        }

        mutating func step(_ tick: Int64, _ ports: BeadAnimation.Ports) {
            let paced = ports.wired(port)
            if !started {
                started = true
                if paced {
                    lastPlace = tick
                }
            }
            var place = !paced
            if paced, let k = Self.period(ports.steps(port)) {
                place = tick - lastPlace >= k
            }
            guard place else {
                return
            }
            ports.place(port, cur)
            if paced {
                lastPlace = tick
            }
        }
    }

    var cur = NodeKind.noValue
    var drivers: [HeldDriver]?

    mutating func step(_ tick: Int64, _ ports: inout BeadAnimation.Ports) {
        var ds = drivers ?? start(ports)
        if let v = ports.recv("In") {
            if v != cur {
                ports.show(Interior.held(v))
            }
            cur = v
            for i in ds.indices {
                ds[i].cur = v
            }
        }
        for i in ds.indices {
            ds[i].step(tick, ports)
        }
        drivers = ds
    }

    func start(_ ports: BeadAnimation.Ports) -> [HeldDriver] {
        ports.show(Interior.held(NodeKind.noValue))
        return [HeldDriver(port: "Out")] + (ports.wired("OutFanout") ? [HeldDriver(port: "OutFanout")] : [])
    }
}
