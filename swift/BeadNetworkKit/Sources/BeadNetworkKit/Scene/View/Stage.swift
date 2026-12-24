import Combine
import SwiftUI
import RealityKit

@MainActor
public final class Stage {
    let view: ARView
    private let root = AnchorEntity(world: .zero)
    private var shown: Entity?
    private var frame: (() -> Void)?
    private var update: (any Cancellable)?

    public init() {
        #if canImport(UIKit)
        view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        #else
        view = ARView(frame: .zero)
        view.autoresizingMask = [.width, .height]
        #endif
        view.environment.background = .color(.clear)
        view.scene.addAnchor(root)
        update = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            MainActor.assumeIsolated { self?.frame?() }
        }
    }

    func show(_ scene: Entity, frame: (() -> Void)? = nil) {
        shown?.removeFromParent()
        shown = scene
        self.frame = frame
        root.addChild(scene)
    }

    func hide(_ scene: Entity) {
        guard shown === scene else {
            return
        }
        scene.removeFromParent()
        shown = nil
        frame = nil
    }
}

struct StageView {
    let stage: Stage
}

#if canImport(UIKit)
extension StageView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let holder = UIView()
        stage.view.frame = holder.bounds
        holder.addSubview(stage.view)
        return holder
    }

    func updateUIView(_ holder: UIView, context: Context) {}
}
#else
extension StageView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let holder = NSView()
        stage.view.frame = holder.bounds
        holder.addSubview(stage.view)
        return holder
    }

    func updateNSView(_ holder: NSView, context: Context) {}
}
#endif
