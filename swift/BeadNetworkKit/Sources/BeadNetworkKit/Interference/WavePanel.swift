import SwiftUI

struct WavePanel: View {
    @Bindable var model: WaveModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Two-source interference").font(.headline).padding(.bottom, 6)
                Self.hint("Drag the two sources. Waves from each add point by point: bright where crests meet crests, dark where a crest meets a trough.")
                HStack(spacing: 6) {
                    ForEach(WaveModel.Mode.allCases, id: \.self) { m in
                        Self.button(m.rawValue, on: model.mode == m) { model.mode = m }
                    }
                }
                .padding(.top, 8)
                slider("Wavelength \(Self.trim(model.lambda)) px", $model.lambda, 1...10, step: 0.5)
                slider("Phase difference \(Int(model.phaseDegrees))°", $model.phaseDegrees, 0...360, step: 1)
                slider("Amplitude ratio B/A \(String(format: "%.2f", model.ratio))", $model.ratioPercent, 0...100, step: 1)
                slider("Speed \(Int(model.speed))", $model.speed, 0...100, step: 1)
                Self.button("Restart", on: false) { model.t = 0 }.padding(.top, 8)
                Text("Intensity along the bottom edge (\"screen\")").padding(.top, 10).padding(.bottom, 2)
                ScreenPlot(points: screenPoints)
                    .frame(height: 160)
                    .overlay(Rectangle().stroke(WaveColors.border))
                    .padding(.top, 12)
                Self.hint("Fringe spacing on a far screen ≈ λ·L / d, where d is the source separation and L the distance to the screen.")
                    .padding(.top, 10)
            }
            .padding(14)
        }
        .font(.system(size: 13))
        .foregroundStyle(WaveColors.text)
        .frame(width: 260)
        .background(WaveColors.panel)
        .overlay(alignment: .leading) { Rectangle().fill(WaveColors.border).frame(width: 1) }
    }

    private var screenPoints: [Double] {
        let w = model.size.width
        guard w > 0 else { return [] }
        return stride(from: 0.0, through: 232.0, by: 0.5).map { px in model.screenIntensity(atX: px / 232 * w) }
    }

    private func slider(_ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, step: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
            Slider(value: value, in: range, step: step)
        }
        .padding(.top, 10)
    }

    static func trim(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(v) }

    static func hint(_ s: String) -> some View {
        Text(s).foregroundStyle(WaveColors.hint).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
    }

    static func button(_ title: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
                .padding(5)
                .foregroundStyle(on ? .white : WaveColors.text)
                .background(on ? WaveColors.on : WaveColors.button, in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(on ? WaveColors.on : WaveColors.border))
        }
        .buttonStyle(.plain)
    }
}

struct ScreenPlot: View {
    let points: [Double]

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(WaveColors.background))
            for g in 1..<4 {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: size.height * Double(g) / 4))
                line.addLine(to: CGPoint(x: size.width, y: size.height * Double(g) / 4))
                ctx.stroke(line, with: .color(WaveColors.button), lineWidth: 1)
            }
            guard points.count > 1 else { return }
            let pts = points.enumerated().map { i, v in
                CGPoint(x: Double(i) / Double(points.count - 1) * size.width, y: size.height - 6 - v * (size.height - 12))
            }
            var curve = Path()
            curve.addLines(pts)
            var area = curve
            area.addLine(to: CGPoint(x: size.width, y: size.height))
            area.addLine(to: CGPoint(x: 0, y: size.height))
            area.closeSubpath()
            ctx.fill(area, with: .linearGradient(Gradient(colors: [WaveColors.gold.opacity(0.35), WaveColors.gold.opacity(0)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            ctx.stroke(curve, with: .color(WaveColors.gold), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        }
    }
}
