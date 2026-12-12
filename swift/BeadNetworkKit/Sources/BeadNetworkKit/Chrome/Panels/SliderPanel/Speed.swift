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
        ViewState.set(root, "speed", user)
    }

    public static func nearest(_ user: Double) -> Int {
        settings.indices.min { abs(settings[$0].speed - user) < abs(settings[$1].speed - user) } ?? 0
    }
}

struct SpeedSection: View {
    @Binding var speed: Double

    var body: some View {
        SheetGroup(title: "speed — how fast the network runs") {
            HStack(spacing: 6) {
                Text("speed")
                    .font(.system(size: Board.px, weight: .medium))
                    .foregroundStyle(Board.ink)
                ForEach(Speed.settings, id: \.self) { s in
                    Button(s.shown) { speed = s.speed }
                        .buttonStyle(SheetCell(on: s.speed == speed))
                }
            }
        }
    }
}
