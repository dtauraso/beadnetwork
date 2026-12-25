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
    }
}
