import Foundation

struct TimeStartNode: Kind {
    static let ports: [(name: String, dir: NodeKind.Dir)] = [("In", .in), ("ToNext", .broadcast)]

    var held: Int
    var shown: Int?
    var windowActive = false
    var windowEnd: Int64 = 0

    init(_ data: Topology.KindData) {
        held = data.held ?? NodeKind.noValue
    }

    mutating func step(_ tick: Int64, _ ports: inout BeadAnimation.Ports) {
        if shown == nil {
            shown = NodeKind.noValue
            ports.show(Interior.held(NodeKind.noValue))
        }
        if windowActive {
            while ports.recv("In") != nil {}
        } else if let v = ports.recv("In") {
            consume(v, tick, ports)
        }
        if windowActive && tick >= windowEnd {
            windowActive = false
        }
    }

    mutating func consume(_ v: Int, _ tick: Int64, _ ports: BeadAnimation.Ports) {
        if v != shown {
            ports.show(Interior.held(v))
        }
        shown = v
        let prev = held
        held = v
        guard prev != NodeKind.noValue, ports.place("ToNext", prev) > 0 else {
            return
        }
        let maxTicks = ports.allSteps("ToNext").map { Double($0) * Double(lattice.pulsesPerSlot) }.max() ?? 0
        windowActive = true
        windowEnd = tick + Int64(maxTicks + 0.999999)
    }
}
