import SwiftUI

struct CornerCards: View {
    let path: URL
    let scene: Scenes.Scene
    let live: Package.Live
    let model: Builder.Model
    @Binding var flags: OverlayFlags.State
    let tabs: AnyView?
    let home: () -> Void
    @State private var tree = true
    @State private var step = true
    @State private var overlays = false
    @State private var more = false
    @State private var pole = false

    static let treeSize = CGSize(width: 340, height: 470)
    static let stepSize = CGSize(width: 400, height: 520)

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            ZStack {
                if tree {
                    treeCard
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                if pole && scene.explainer {
                    PoleExplainer { pole = false }
                        .cornerCard(CGSize(width: 440, height: CGFloat.infinity))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                } else if step {
                    LinksPanel(model: model)
                        .cornerCard(Self.stepSize)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
        }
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

    var toolbar: some View {
        HStack(spacing: 6) {
            tool("sidebar.left", on: tree, tree ? "Hide steps" : "Show steps") { flip(&tree, "tree-card") }
            Spacer(minLength: 0)
            tool("house", on: false, "Home", home)
            tool("circle.circle", on: overlays, "Overlays") { overlays.toggle() }
                .popover(isPresented: $overlays) { overlaySheet }
            tool("arrow.up.left.and.arrow.down.right", on: model.framePop, "Frame") {
                pole = false
                if !step {
                    flip(&step, "step-card")
                }
                model.openFrame(!model.framePop)
            }
            if scene.explainer {
                tool("info.circle", on: pole, pole ? "Close the pole explainer" : "Open the pole explainer") { pole.toggle() }
            }
            tool("rectangle.bottomhalf.inset.filled", on: step && !pole, step && !pole ? "Hide the open step" : "Show the open step") {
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
        .padding(.horizontal, 12)
        .frame(height: 50)
        .overlay {
            if let tabs {
                tabs
            }
        }
        .background(.regularMaterial)
        .overlay(alignment: .bottom) { Rectangle().fill(Card.sep).frame(height: 1) }
        .environment(\.colorScheme, .light)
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

    func tool(_ name: String, on: Bool, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 20))
                .foregroundStyle(Card.blue)
                .frame(width: Card.touch, height: Card.touch)
                .background(on ? Card.blue.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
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
