public enum clock {
    public static let msPerTick = 16

    public struct Pulse: Sendable, Hashable {
        public var frame: Int64 = 0
        public var ms: Double = 0
        public var scaledMs: Double = 0
        public var speed: Double = 1

        public init() {}

        init(frame: Int64, ms: Double, scaledMs: Double, speed: Double) {
            self.frame = frame
            self.ms = ms
            self.scaledMs = scaledMs
            self.speed = speed
        }

        public var tick: Int64 {
            Int64(scaledMs / Double(msPerTick))
        }

        public func humanTick(_ tickMs: Int) -> Int64 {
            Int64(ms / Double(max(tickMs, 1)))
        }

        func next(atMs: Double, speed: Double) -> Pulse {
            let dt = max(atMs - ms, 0)
            return Pulse(frame: frame + 1, ms: max(atMs, ms), scaledMs: scaledMs + dt * self.speed, speed: speed)
        }
    }
}
