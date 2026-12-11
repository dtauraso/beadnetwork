import QuartzCore
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension clock {
    @MainActor
    public final class Source: NSObject {
        public private(set) var latest = Pulse()

        private var speed: Double = 1

        private var startSeconds: Double?

        private var sinks: [(Pulse) -> Bool] = []

        private var link: CADisplayLink?

        public override init() {
            super.init()
        }

        public var gesturing = false {
            didSet { pace() }
        }

        public func setSpeed(_ speed: Double) {
            self.speed = max(speed, 0)
            pace()
        }

        private var rate: CAFrameRateRange {
            speed == 0 && !gesturing
                ? CAFrameRateRange(minimum: 4, maximum: 15, preferred: 10)
                : CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        }

        private func pace() {
            link?.preferredFrameRateRange = rate
        }

        public func add<M: Sendable>(_ inbox: AsyncStream<M>.Continuation, _ wrap: @escaping @Sendable (Pulse) -> M) {
            sinks.append { pulse in
                switch inbox.yield(wrap(pulse)) {
                case .enqueued: return true
                case .terminated: return false
                case .dropped: preconditionFailure("clock.Source.add: a task's inbox is full and dropped a pulse")
                @unknown default: preconditionFailure("clock.Source.add: an unknown yield result")
                }
            }
        }

        public func frame(atSeconds seconds: Double) {
            let s = Trace.clock.beginInterval("pulse")
            defer { Trace.clock.endInterval("pulse", s) }
            let start = startSeconds ?? seconds
            startSeconds = start
            latest = latest.next(atMs: (seconds - start) * 1000, speed: speed)
            sinks.removeAll { !$0(latest) }
        }

        public func start() {
            precondition(link == nil, "clock.Source.start: the display link is already running")
            #if canImport(UIKit)
            let l = CADisplayLink(target: self, selector: #selector(step))
            #else
            guard let l = NSScreen.main?.displayLink(target: self, selector: #selector(step)) else {
                preconditionFailure("clock.Source.start: no screen to drive the pulse")
            }
            #endif
            l.preferredFrameRateRange = rate
            l.add(to: .main, forMode: .common)
            link = l
        }

        public func stop() {
            link?.invalidate()
            link = nil
        }

        @objc private func step(_ link: CADisplayLink) {
            frame(atSeconds: link.targetTimestamp)
        }
    }
}
