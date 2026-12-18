import SwiftUI
import BeadNetworkKit

struct ContentView: View {
    @State private var scene: Startup.Scene?
    @State private var network: Startup.Network?
    @State private var live: Package.Live?
    @State private var field = false
    @State private var problem: String?
    @State private var tried = false
    @State private var loads = 0
    @State private var entries: [Scenes.Entry] = []
    @State private var loaded = 0
    @State private var stopping: [Task<Void, Never>] = []
    @State private var tab = 0

    var body: some View {
        Group {
            if entries.isEmpty {
                current
            } else {
                TabView(selection: $tab) {
                    ForEach(Array(entries.enumerated()), id: \.offset) { i, e in
                        Tab(value: i) {
                            NavigationStack {
                                if i == tab {
                                    current
                                } else {
                                    Color.clear
                                }
                            }
                        } label: {
                            Text(e.scene.name)
                        }
                    }
                }
                .onChange(of: tab) { _, i in
                    if SceneTabs.select(entries, i, loaded: loaded) {
                        reload()
                    }
                }
            }
        }
        .preferredColorScheme(field ? .dark : .light)
    }

    @ViewBuilder private var current: some View {
        Group {
            if field {
                InterferenceView()
                    .id(loads)
            } else if let network {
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
                    .task(id: loads) {
                        for t in stopping {
                            await t.value
                        }
                        stopping = []
                        open()
                    }
            }
        }
    }

    private func reload() {
        stopping = (scene?.tasks ?? []) + (network?.tasks ?? [])
        for t in stopping {
            t.cancel()
        }
        scene = nil
        network = nil
        field = false
        tried = false
        loads += 1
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
        tab = loaded
        let entry = entries[loaded]
        if entry.scene.field {
            field = true
            return
        }
        do {
            if live?.url != entry.url {
                live = try Package.Live.open(entry.url)
            }
            guard let live else { return }
            if Startup.isNetwork(live.doc) {
                network = try Startup.loadNetwork(live)
                return
            }
            scene = try Startup.load(live, top: Scenes.openTopStep(entry.url, live.doc))
        } catch {
            problem = "\(entry.scene.dir): \(error)"
        }
    }
}
