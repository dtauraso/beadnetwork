import SwiftUI

struct OverlaysDock: View {
    let path: URL
    let live: Package.Live
    let scene: Scenes.Scene
    @Binding var flags: OverlayFlags.State
    var speed: Binding<Double>?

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

    func setAll(_ names: [String], _ on: Bool) {
        var next = flags
        for n in names {
            next[n] = on
        }
        flags = OverlayFlags.forScene(next, scene)
        OverlayFlags.save(path, flags)
    }

    var body: some View {
        let open = Set(OverlayFlags.toggleable(scene))
        Menu {
            ForEach(OverlayFlags.dockRows, id: \.name) { row in
                let shown = row.flags.filter(open.contains)
                if !shown.isEmpty {
                    Section(row.name) {
                        if !scene.overlaysDock && shown.count > 1 {
                            let on = shown.filter { flags[$0] }.count
                            Button("Turn all \(row.name) \(on == 0 ? "on" : "off") (\(on)/\(shown.count))") {
                                setAll(shown, on == 0)
                            }
                        }
                        ForEach(shown, id: \.self) { f in
                            Toggle(OverlayFlags.label(f), isOn: binding(f))
                        }
                    }
                }
            }
            if let speed, scene.speedSlider, scene.overlaysDock {
                SpeedSection(speed: speed)
            }
            if scene.anglesPill {
                TiltRingSection(live: live)
            }
        } label: {
            HStack(spacing: 6) {
                Text(OverlayFlags.dockLabel)
                Text("▲").font(.system(size: 9))
            }
            .chip()
        }
        #if os(iOS)
        .menuActionDismissBehavior(.disabled)
        #endif
        .menuOrder(.fixed)
        .buttonStyle(.plain)
    }
}
