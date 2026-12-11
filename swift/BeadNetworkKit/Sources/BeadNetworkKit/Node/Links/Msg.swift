extension Links {
    public static let all = "*"

    public static let kBoth = "both"

    public struct Amount: Sendable, Hashable {
        public var pair: String
        public var d: Axis.Ints

        public init(pair: String, d: Axis.Ints) {
            self.pair = pair
            self.d = d
        }
    }

    public struct SetRef: Sendable, Hashable {
        public var k: String
        public var v: Int

        public init(k: String, v: Int) {
            self.k = k
            self.v = v
        }
    }

    public enum Msg: Sendable {
        case amount(Amount)
        case select(name: String)
        case setS(Int)
        case setTickMs(Int)
        case setRef(SetRef)
        case connect(from: String)
        case disconnect(from: String)
        case read(CheckedContinuation<State?, Never>)
        case pulse(clock.Pulse)
    }

    public struct Envelope: Sendable {
        public var to: String
        public var msg: Msg

        public init(to: String, msg: Msg) {
            self.to = to
            self.msg = msg
        }
    }
}
