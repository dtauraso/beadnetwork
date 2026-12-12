import SwiftUI

extension Orbit {
    public struct TwoTouch: Sendable {
        public let pinch: Pinch
        public let start: CGPoint
        public var now: CGPoint
        public var magnification = 1.0

        public init(_ pinch: Pinch, at p: CGPoint) {
            self.pinch = pinch
            start = p
            now = p
        }

        public func viewpoint(_ view: View) -> Camera.Viewpoint {
            pinch.apply(magnification, view, start.x - now.x, start.y - now.y)
        }

        static func centroid(_ events: SpatialEventCollection) -> CGPoint? {
            let active = events.filter { $0.phase == .active }
            guard active.count == 2 else {
                return nil
            }
            let a = active[0].location
            let b = active[1].location
            return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }

        @MainActor
        static func fingers(_ changed: @escaping @MainActor (CGPoint?) -> Void) -> some Gesture {
            SpatialEventGesture()
                .onChanged { changed(centroid($0)) }
                .onEnded { _ in changed(nil) }
        }
    }
}
