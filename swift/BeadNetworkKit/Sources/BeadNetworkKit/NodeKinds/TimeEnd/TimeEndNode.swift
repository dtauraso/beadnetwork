import Foundation

struct TimeEndNode: Kind {
    static let ports: [(name: String, dir: NodeKind.Dir)] = [("In", .in)]

    var held: Int
    var shown: Int?

    init(_ data: Topology.KindData) {
        held = data.held ?? NodeKind.noValue
    }

    mutating func step(_ tick: Int64, _ ports: inout BeadAnimation.Ports) {
        if shown == nil {
            shown = NodeKind.noValue
            ports.show(Interior.held(NodeKind.noValue))
        }
        guard let v = ports.recv("In") else {
            return
        }
        if v != shown {
            ports.show(Interior.held(v))
        }
        shown = v
        held = v
    }
}
