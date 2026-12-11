import SwiftUI
import BeadNetworkKit

struct ContentView: View {
    @State private var scene: Startup.Scene?
    @State private var network: Startup.Network?
    @State private var problem: String?
    @State private var tried = false
    @State private var loads = 0
    @State private var entries: [Scenes.Entry] = []
    @State private var loaded = 0

    var body: some View {
        Group {
            if let network {
                NetworkView(network: network, reload: reload)
                    .id(loads)
            } else if let scene {
                SceneView(scene: scene, reload: reload)
                    .id(loads)
            } else if tried {
                ZStack(alignment: .top) {
                    RenderCheck()
                    if let problem {
                        Text(problem)
                            .font(.system(size: 15, design: .monospaced))
                            .padding(12)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
                            .padding(.top, 64)
                    }
                }
            } else {
                Boot()
            }
        }
        .overlay(alignment: .top) {
            if entries.count > 1 {
                SceneTabs(entries: entries, selected: loaded, open: reload)
                    .padding(.top, 8)
            }
        }
        .task {
            open()
        }
    }

    private func reload() {
        for t in (scene?.tasks ?? []) + (network?.tasks ?? []) {
            t.cancel()
        }
        scene = nil
        network = nil
        tried = false
        loads += 1
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            open()
        }
    }

    private func open() {
        defer { tried = true }
        problem = nil
        entries = Scenes.list()
        guard !entries.isEmpty else {
            problem = "no scene in Documents"
            return
        }
        loaded = Scenes.selectedIndex(entries)
        let entry = entries[loaded]
        do {
            if Startup.isNetwork(entry.url) {
                network = try Startup.loadNetwork(entry.url)
                return
            }
            scene = try Startup.load(entry.url)
        } catch {
            problem = "\(entry.scene.dir): \(error)"
        }
    }
}
