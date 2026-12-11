import Foundation

extension Startup {
    public struct SceneSphere: Sendable, Hashable {
        public var center: Link.Vec3
        public var radius: Double
    }

    public static func loadSceneSphere(_ scene: URL) -> SceneSphere? {
        func read(_ name: String) -> Double? {
            Files.read(scene.appending(path: "view/sphere/\(name).bin"), as: Double.self)
        }
        guard let x = read("cx"), let y = read("cy"), let z = read("cz"), let r = read("radius") else {
            return nil
        }
        return SceneSphere(center: Link.Vec3(x, y, z), radius: r)
    }
}
