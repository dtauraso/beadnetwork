import SwiftUI

public struct InterferenceView: View {
    @State private var model = WaveModel()
    @State private var dragging: Int?

    public init() {}

    public var body: some View {
        HStack(spacing: 0) {
            GeometryReader { geo in
                ZStack(alignment: .bottomLeading) {
                    FieldMetal(model: model)
                    FieldOverlay(model: model)
                        .contentShape(Rectangle())
                        .gesture(drag)
                    pause
                }
                .onAppear { model.fit(geo.size) }
                .onChange(of: geo.size) { _, s in model.fit(s) }
            }
            WavePanel(model: model)
        }
        .background(WaveColors.background)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                if dragging == nil {
                    dragging = model.hit(v.startLocation) ?? -1
                }
                if let i = dragging, i >= 0 {
                    model.move(i, to: v.location)
                }
            }
            .onEnded { _ in
                if let i = dragging, i >= 0 {
                    model.t = 0
                }
                dragging = nil
            }
    }

    private var pause: some View {
        Button {
            model.paused.toggle()
        } label: {
            Text(model.paused ? "▶" : "❚❚")
                .font(.system(size: 18))
                .foregroundStyle(WaveColors.text)
                .frame(width: 48, height: 48)
                .background(WaveColors.panel.opacity(0.85), in: Circle())
                .overlay(Circle().stroke(Color(red: 72 / 255, green: 79 / 255, blue: 88 / 255)))
        }
        .buttonStyle(.plain)
        .padding(16)
    }
}
