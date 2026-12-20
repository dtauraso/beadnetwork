import SwiftUI

struct RingCards: View {
    let path: URL
    let scene: Scenes.Scene
    let live: Package.Live
    @Binding var flags: OverlayFlags.State
    @Binding var speed: Double
    @Binding var placing: String?
    let palette: [String]
    let refused: String?
    let selected: String
    let canDelete: Bool
    let delete: () -> Void
    let home: () -> Void
    @State private var ring = true
    @State private var overlays = false
    @State private var points: Int32 = 0

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 8) {
                Spacer(minLength: 0)
                if let placing {
                    note("Tap to place a \(placing) node") {
                        Button("Cancel") { self.placing = nil }
                            .buttonStyle(CardPill())
                    }
                }
                if let refused {
                    note(refused) { EmptyView() }
                }
                if !selected.isEmpty && canDelete {
                    Button("Delete \(selected)", role: .destructive, action: delete)
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .controlSize(.large)
                        .keyboardShortcut(.delete, modifiers: [])
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 12) {
                Spacer(minLength: 0)
                if ring && (scene.speedSlider || scene.anglesPill) {
                    ringCard
                        .cornerCard(CGSize(width: 400, height: 360))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if scene.speedSlider || scene.anglesPill {
                    CornerButton("Ring", "slider.horizontal.3", on: ring) {
                        ring.toggle()
                        ViewState.set(path, "ring-card", ring)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
        .overlay(alignment: .topTrailing) {
            if overlays {
                OverlaysDock(path: path, scene: scene, flags: $flags)
                    .frame(width: 440, height: 340)
                    .boardPanel()
                    .cornerCard(CGSize(width: 440, height: 340))
                    .padding(16)
            }
        }
        .toolbar { items }
        .onAppear {
            ring = ViewState.bool(path, "ring-card") ?? true
            points = TiltRing.load(live)
        }
    }

    @ToolbarContentBuilder var items: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Home", systemImage: "house", action: home)
            if !palette.isEmpty {
                Menu("Nodes", systemImage: "plus") {
                    ForEach(palette, id: \.self) { k in
                        Button(k) { placing = k }
                    }
                }
                .menuOrder(.fixed)
            }
            Toggle(isOn: $overlays) {
                Label("Overlays", systemImage: "circle.circle")
            }
            .toggleStyle(.button)
        }
    }

    var ringCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ring").font(.system(size: Card.title, weight: .bold))
            if scene.speedSlider {
                VStack(alignment: .leading, spacing: 6) {
                    CardHeader(title: "Speed", trailing: "how fast it runs")
                    CardGroup {
                        HStack(spacing: 6) {
                            ForEach(Speed.settings, id: \.self) { s in
                                Button(s.shown) { speed = s.speed }
                                    .buttonStyle(CardPill(lit: s.speed == speed))
                            }
                        }
                        .cardCell(min: 56)
                    }
                }
            }
            if scene.anglesPill {
                VStack(alignment: .leading, spacing: 6) {
                    CardHeader(title: "Tilt ring", trailing: "steps of \(TiltRing.pointsStep), \(TiltRing.pointsMin) to \(TiltRing.pointsMax)")
                    CardGroup {
                        HStack {
                            Text(TiltRing.latticeName).font(.system(size: 16))
                            Spacer()
                            CardStepper(value: "\(points)") { by in
                                let d = Int32(by) * TiltRing.pointsStep
                                let next = points + d
                                if next >= TiltRing.pointsMin && next <= TiltRing.pointsMax && TiltRing.set(live, next) {
                                    points = next
                                }
                            }
                        }
                        .cardCell(min: 56)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    func note<Trailing: View>(_ text: String, @ViewBuilder _ trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            Text(text).font(.system(size: 15))
            trailing()
        }
        .padding(.horizontal, 14)
        .frame(minHeight: Card.touch + 8)
        .cardSurface()
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
    }
}
