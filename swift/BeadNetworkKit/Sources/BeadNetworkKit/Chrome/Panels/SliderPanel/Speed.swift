import SwiftUI

public enum Speed {
    public struct Setting: Sendable, Hashable {
        public let speed: Double
        public let shown: String
    }

    public static let label = "Speed"
    public static let settings = [
        Setting(speed: 0, shown: "0"),
        Setting(speed: 0.25, shown: "1/4"),
        Setting(speed: 0.5, shown: "1/2"),
        Setting(speed: 0.75, shown: "3/4"),
        Setting(speed: 1, shown: "1"),
        Setting(speed: 2, shown: "2"),
    ]

    public static func clockSpeed(_ user: Double, _ scene: Scenes.Scene) -> Double {
        scene.clockDivisor > 0 ? user / scene.clockDivisor : user
    }

    public static func save(_ root: URL, _ user: Double) {
        let url = Scenes.viewFilePath(root, "speed.bin")
        do {
            try Files.writeAtomic(url, user)
        } catch {
            Files.log.error("speed: \(url.path, privacy: .public): \(error, privacy: .public)")
        }
    }

    public static func nearest(_ user: Double) -> Int {
        settings.indices.min { abs(settings[$0].speed - user) < abs(settings[$1].speed - user) } ?? 0
    }
}

struct SpeedSection: View {
    @Binding var speed: Double

    var body: some View {
        Section("speed — how fast the network runs") {
            Picker(Speed.label, selection: $speed) {
                ForEach(Speed.settings, id: \.self) { s in
                    Text(s.shown).tag(s.speed)
                }
            }
            .pickerStyle(.inline)
        }
    }
}

struct SpeedPanel: View {
    @Binding var speed: Double

    var body: some View {
        let i = Binding<Double>(
            get: { Double(Speed.nearest(speed)) },
            set: { speed = Speed.settings[Int($0.rounded())].speed }
        )
        HStack(spacing: 8) {
            Text("\(Speed.label) \(Speed.settings[Speed.nearest(speed)].shown)")
                .monospacedDigit()
            Slider(value: i, in: 0...Double(Speed.settings.count - 1), step: 1)
                .frame(width: 140)
        }
        .font(.callout)
        .padding(8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
