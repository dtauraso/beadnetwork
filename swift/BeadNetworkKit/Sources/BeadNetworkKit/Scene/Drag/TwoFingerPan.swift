#if canImport(UIKit)
import SwiftUI
import UIKit

struct TwoFingerPan: UIGestureRecognizerRepresentable {
    var began: () -> Void
    var changed: (Double, Double) -> Void
    var ended: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.minimumNumberOfTouches = 2
        g.maximumNumberOfTouches = 2
        g.allowedScrollTypesMask = .continuous
        g.delegate = context.coordinator
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        switch g.state {
        case .began:
            began()
            fallthrough
        case .changed:
            let t = g.translation(in: g.view)
            g.setTranslation(.zero, in: g.view)
            changed(-t.x, -t.y)
        case .ended, .cancelled, .failed:
            ended()
        default:
            break
        }
    }
}
#endif
