import SwiftUI
import BeadNetworkKit

struct ContentView: View {
    @State private var model: Builder.Model?
    @State private var network: Startup.Network?
    @State private var problem: String?
    @State private var tried = false
    @State private var loads = 0
    @State private var entries: [Scenes.Entry] = []
    @State private var loaded = 0
    @State private var stopping: [Task<Void, Never>] = []
    @State private var changes: [@MainActor () throws -> Void] = []
    @State private var tab = 0
    @State private var stage3D = Stage()

    var body: some View {
        Group {
            if entries.isEmpty {
                current
            } else {
                TabView(selection: $tab) {
                    ForEach(Array(entries.enumerated()), id: \.offset) { i, e in
                        Tab(value: i) {
                            NavigationStack {
                                if i == tab && (i == loaded || model == nil && network == nil) {
                                    current
                                } else {
                                    Color.clear
                                }
                            }                        } label: {
                            Text(e.scene.name)
                        }
                    }
                }
                .onChange(of: tab) { _, i in
                    if SceneTabs.select(entries, i, loaded: loaded) {
                        reload {}
                    }
                }
            }
        }
        .preferredColorScheme(.light)
    }

    @ViewBuilder private var current: some View {
        Group {
            if let network {
                NetworkView(network: network, on: stage3D, reload: reload)
                    .id(loads)
            } else if let model {
                SceneView(model: model, on: stage3D, reload: reload)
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
                        if Task.isCancelled {
                            return
                        }
                        stopping = []
                        open()
                    }
            }
        }
    }

    private func reload(_ change: @escaping @MainActor () throws -> Void) {
        changes.append(change)
        if let model {
            stopping.append(Task { await model.scene.stop() })
        }
        if let network {
            stopping.append(Task { await network.stop() })
        }
        model = nil
        network = nil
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
        do {
            while !changes.isEmpty {
                try changes.removeFirst()()
            }
            if try RingFiles.isRing(entry.url) {
                network = try Startup.loadNetwork(entry.url)
                return
            }
            model = Builder.Model(scene: try Startup.open(entry.url))
        } catch {
            problem = "\(entry.scene.dir): \(error)"
        }
    }
}
