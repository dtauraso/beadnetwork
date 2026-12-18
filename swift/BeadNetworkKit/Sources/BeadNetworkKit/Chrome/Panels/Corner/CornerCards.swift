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

    static let treeSize = CGSize(width: 340, height: 470)
    static let stepSize = CGSize(width: 400, height: 520)

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 12) {
                toolbar
                if tree {
                    ScrollView {
                        StepList(model: model, inline: false)
                            .padding(12)
                    }
                    .boardPanel()
                    .cornerCard(Self.treeSize)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if step {
                LinksPanel(model: model, tree: false)
                    .cornerCard(Self.stepSize)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
        .onAppear {
            tree = ViewState.bool(path, "tree-card") ?? true
            step = ViewState.bool(path, "step-card") ?? true
        }
    }

    var toolbar: some View {
        HStack(spacing: 10) {
            Button { flip(&tree, "tree-card") } label: { glyph("sidebar.left") }
                .buttonStyle(ToolButton(active: tree))
                .accessibilityLabel(tree ? "Hide steps" : "Show steps")
            Spacer(minLength: 0)
            Button(action: home) { Text(FitButton.label).font(.system(size: 20, weight: .semibold)) }
                .buttonStyle(ToolButton())
                .accessibilityLabel("Home")
            Button { overlays.toggle() } label: { glyph("circle.dashed") }
                .buttonStyle(ToolButton(active: overlays))
                .accessibilityLabel("Overlays")
                .popover(isPresented: $overlays) { overlaySheet }
            Button {
                if !step {
                    flip(&step, "step-card")
                }
                model.openFrame(!model.framePop)
            } label: { glyph("arrow.up.left.and.arrow.down.right") }
                .buttonStyle(ToolButton(active: model.framePop))
                .accessibilityLabel("Frame")
            Button { flip(&step, "step-card") } label: { glyph("rectangle.bottomhalf.inset.filled") }
                .buttonStyle(ToolButton(active: step))
                .accessibilityLabel(step ? "Hide the open step" : "Show the open step")
        }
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

    func glyph(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 19, weight: .semibold))
    }
}

extension View {
    func cornerCard(_ size: CGSize) -> some View {
        frame(width: size.width)
            .frame(maxHeight: size.height)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Board.guide))
            .shadow(color: .black.opacity(0.25), radius: 14, y: 4)
    }
}

struct ToolButton: ButtonStyle {
    var active = false

    static let side: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: Self.side, height: Self.side)
            .foregroundStyle(active ? Theme.accentInk : Theme.text)
            .background(active ? Theme.accent : Theme.chip, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(active ? Theme.accent : Theme.border))
            .contentShape(RoundedRectangle(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
