import SwiftUI

struct OverlaysDock: View {
    let path: URL
    let scene: Scenes.Scene
    @Binding var flags: OverlayFlags.State

    func binding(_ name: String) -> Binding<Bool> {
        Binding(
            get: { flags[name] },
            set: { on in
                var next = flags
                next[name] = on
                flags = OverlayFlags.forScene(next, scene)
                OverlayFlags.save(path, flags)
            }
        )
    }

    var body: some View {
        let open = Set(OverlayFlags.toggleable(scene))
        Menu(OverlayFlags.dockLabel) {
            ForEach(OverlayFlags.dockRows, id: \.name) { row in
                let shown = row.flags.filter(open.contains)
                if !shown.isEmpty {
                    Section(row.name) {
                        ForEach(shown, id: \.self) { f in
                            Toggle(OverlayFlags.label(f), isOn: binding(f))
                        }
                    }
                }
            }
            if scene.anglesPill {
                TiltRingSection(path: path)
            }
        }
        #if os(iOS)
        .menuActionDismissBehavior(.disabled)
        #endif
        .menuOrder(.fixed)
        .buttonStyle(.borderedProminent)
    }
}
