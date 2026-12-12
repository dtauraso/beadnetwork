import Foundation

public enum StepStore {
    public struct LockOn: Sendable, Hashable {
        public var phi = false
        public var theta = false
        public var r = false
    }

    public struct Step: Sendable, Hashable {
        public var lockAll = Axis.Ints()
        public var on = LockOn()
        public var both = false
        public var scale = 0

        public var playScale: Int { max(1, scale) }

        public var locks: Axis.Ints {
            var l = lockAll
            if !on.phi { l.phi = 0 }
            if !on.theta { l.theta = 0 }
            if !on.r { l.r = 0 }
            return l
        }

        init(_ f: Package.StepFile) {
            lockAll = Axis.Ints(phi: f.locks.phi, theta: f.locks.theta, r: f.locks.r)
            on = LockOn(phi: f.lockOn.phi, theta: f.lockOn.theta, r: f.lockOn.r)
            both = f.both
            scale = f.playScale
        }

        func put(_ f: inout Package.StepFile) {
            f.locks = Package.Index(phi: lockAll.phi, theta: lockAll.theta, r: lockAll.r)
            f.lockOn = Package.Lock(phi: on.phi, theta: on.theta, r: on.r)
            f.both = both
            f.playScale = playScale
        }
    }

    public static func pathKey(_ p: [Int]) -> String { p.map(String.init).joined(separator: "/") }

    public static func parsePath(_ s: String) -> [Int] {
        s.split(separator: "/", omittingEmptySubsequences: false).compactMap { part in
            guard let n = Int(part), n > 0 else { return nil }
            return n
        }
    }
}
