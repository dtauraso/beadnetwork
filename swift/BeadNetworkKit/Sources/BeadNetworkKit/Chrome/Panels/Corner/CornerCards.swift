import SwiftUI

struct CornerCards: View {
    let path: URL
    let scene: Scenes.Scene
    let live: Package.Live
    let model: Builder.Model
    @Binding var flags: OverlayFlags.State
    let home: () -> Void
    @State private var tree = true
    @State private var step = true
    @State private var overlays = false
    @State private var more = false
    @State private var pole = false

    static let treeSize = CGSize(width: 340, height: 470)
    static let stepSize = CGSize(width: 400, height: 520)

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                Spacer(minLength: 0)
                if tree {
                    treeCard
                }
                corner("Steps", "sidebar.left", on: tree) { flip(&tree, "tree-card") }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 12) {
                if pole && scene.explainer {
                    PoleExplainer { pole = false }
                        .cornerCard(CGSize(width: 440, height: CGFloat.infinity))
                } else {
                    Spacer(minLength: 0)
                    if step {
                        LinksPanel(model: model)
                            .cornerCard(Self.stepSize)
                    }
                }
                corner("Open step", "rectangle.bottomhalf.inset.filled", on: step && !pole) {
                    if pole {
                        pole = false
                        if !step {
                            flip(&step, "step-card")
                        }
                    } else {
                        flip(&step, "step-card")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
        .toolbar { items }
        .onAppear {
            tree = ViewState.bool(path, "tree-card") ?? true
            step = ViewState.bool(path, "step-card") ?? true
        }
    }

    var treeCard: some View {
        ScrollView {
            StepList(model: model)
                .padding(16)
        }
        .onScrollGeometryChange(for: Bool.self) { g in
            g.contentSize.height - g.contentOffset.y - g.containerSize.height > 4
        } action: { _, m in
            more = m
        }
        .overlay(alignment: .bottom) {
            if more {
                Text("more steps — scroll ↓")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Card.label2)
                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .bottom)
                    .padding(.bottom, 10)
                    .background(LinearGradient(colors: [Card.back.opacity(0), Card.back], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6)))
                    .allowsHitTesting(false)
            }
        }
        .cardSurface()
        .cornerCard(Self.treeSize)
    }

    @ToolbarContentBuilder var items: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Home", systemImage: "house", action: home)
            Button("Overlays", systemImage: "circle.circle") { overlays.toggle() }
                .popover(isPresented: $overlays) { overlaySheet }
            item("Frame", "arrow.up.left.and.arrow.down.right", on: model.framePop) {
                pole = false
                if !step {
                    flip(&step, "step-card")
                }
                model.openFrame(!model.framePop)
            }
            if scene.explainer {
                item("Pole explainer", "info.circle", on: pole) { pole.toggle() }
            }
        }
    }

    @ViewBuilder func corner(_ label: String, _ name: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        let icon = Image(systemName: name)
            .font(.system(size: 20))
            .frame(width: Card.touch, height: Card.touch)
        if on {
            Button(action: action) { icon }
                .buttonStyle(.glassProminent)
                .accessibilityLabel(label)
        } else {
            Button(action: action) { icon }
                .buttonStyle(.glass)
                .accessibilityLabel(label)
        }
    }

    func item(_ label: String, _ name: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Toggle(isOn: Binding(get: { on }, set: { _ in action() })) {
            Label(label, systemImage: name)
        }
        .toggleStyle(.button)
    }

    var overlaySheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            OverlaysDock(path: path, scene: scene, flags: $flags)
            if scene.anglesPill {
                TiltRingSection(live: live)
            }
        }
        .frame(width: 440, height: scene.anglesPill ? 420 : 340)
        .boardPanel()
    }

    func flip(_ on: inout Bool, _ key: String) {
        on.toggle()
        ViewState.set(path, key, on)
    }

}

extension View {
    func cornerCard(_ size: CGSize) -> some View {
        frame(width: size.width)
            .frame(maxHeight: size.height)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.black.opacity(0.06)))
            .shadow(color: .black.opacity(0.14), radius: 15, y: 8)
    }
}
