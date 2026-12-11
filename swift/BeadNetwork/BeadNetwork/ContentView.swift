import SwiftUI
import BeadNetworkKit

struct ContentView: View {
    @State private var scene: Startup.Scene?
    @State private var problem: String?
    @State private var tried = false

    var body: some View {
        Group {
            if let scene {
                SceneView(scene: scene)
            } else if tried {
                ZStack(alignment: .top) {
                    RenderCheck()
                    if let problem {
                        Text(problem)
                            .font(.system(size: 15, design: .monospaced))
                            .padding(12)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
                            .padding(.top, 40)
                    }
                }
            }
        }
        .task {
            open()
        }
    }

    private func open() {
        defer { tried = true }
        let entries = Scenes.list()
        guard !entries.isEmpty else {
            problem = "no scene in Documents"
            return
        }
        let entry = entries[Scenes.selectedIndex(entries)]
        do {
            scene = try Startup.load(entry.url)
        } catch {
            problem = "\(entry.scene.dir): \(error)"
        }
    }
}
