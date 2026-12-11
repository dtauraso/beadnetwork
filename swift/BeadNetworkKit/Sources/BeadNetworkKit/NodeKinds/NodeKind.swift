import Foundation

public enum NodeKind: String, CaseIterable, Sendable {
    case input = "Input"
    case pulse = "Pulse"
    case pulseLeft = "PulseLeft"
    case pulseRight = "PulseRight"
    case time = "Time"
    case timeStart = "TimeStart"
    case timeEnd = "TimeEnd"
    case selectLeft = "SelectLeft"
    case selectRight = "SelectRight"

    public enum Dir: Sendable {
        case `in`, out, broadcast
    }

    public static let noValue = -1

    public var ports: [(name: String, dir: Dir)] {
        switch self {
        case .input: InputNode.ports
        case .pulse: PulseNode.ports
        case .pulseLeft: PulseLeftNode.ports
        case .pulseRight: PulseRightNode.ports
        case .time: TimeNode.ports
        case .timeStart: TimeStartNode.ports
        case .timeEnd: TimeEndNode.ports
        case .selectLeft: SelectLeftNode.ports
        case .selectRight: SelectRightNode.ports
        }
    }

    public func build(_ data: Topology.KindData) -> any Kind {
        switch self {
        case .input: InputNode(data)
        case .pulse: PulseNode()
        case .pulseLeft: PulseLeftNode()
        case .pulseRight: PulseRightNode()
        case .time: TimeNode(data)
        case .timeStart: TimeStartNode(data)
        case .timeEnd: TimeEndNode(data)
        case .selectLeft: SelectLeftNode()
        case .selectRight: SelectRightNode()
        }
    }

    public func outPort(_ handle: String) -> String? {
        for p in ports {
            switch p.dir {
            case .out where p.name == handle:
                return p.name
            case .broadcast where handle.hasPrefix(p.name) && handle.dropFirst(p.name.count).allSatisfy(\.isNumber) && handle.count > p.name.count:
                return p.name
            default:
                continue
            }
        }
        return nil
    }

    public func hasIn(_ port: String) -> Bool {
        ports.contains { $0.name == port && $0.dir == .in }
    }
}
