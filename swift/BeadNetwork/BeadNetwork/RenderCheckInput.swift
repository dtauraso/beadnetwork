import SwiftUI
import UIKit

struct KeyButton: View {
    var title: String
    var symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 17, weight: .medium))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
    }
}

struct InputLog {
    var key = "—"
    var touch = "—"
    var hover = "—"
    var wheel = "—"
    var pinch = "—"
    var twoFinger = "—"
    var keyCount = 0
}

struct TwoFingerDrag: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.minimumNumberOfTouches = 2
        g.maximumNumberOfTouches = 2
        g.delegate = context.coordinator
        return g
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        onChange(g.translation(in: g.view))
    }
}

struct WheelGesture: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.allowedScrollTypesMask = .all
        g.allowedTouchTypes = []
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        onChange(g.translation(in: g.view))
    }
}

struct HoverGesture: UIGestureRecognizerRepresentable {
    var onChange: (CGPoint, Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIHoverGestureRecognizer {
        UIHoverGestureRecognizer()
    }

    func handleUIGestureRecognizerAction(_ g: UIHoverGestureRecognizer, context: Context) {
        onChange(g.location(in: g.view), g.state == .ended || g.state == .cancelled)
    }
}
