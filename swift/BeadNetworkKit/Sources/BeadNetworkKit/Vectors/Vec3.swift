import Foundation

public enum Vectors {}

extension Vectors {
    public struct Vec3: Sendable, Hashable {
        public var x: Double
        public var y: Double
        public var z: Double

        public init(_ x: Double, _ y: Double, _ z: Double) {
            self.x = x
            self.y = y
            self.z = z
        }

        public static let zero = Vec3(0, 0, 0)

        public func sub(_ b: Vec3) -> Vec3 { Vec3(x - b.x, y - b.y, z - b.z) }

        public func add(_ b: Vec3) -> Vec3 { Vec3(x + b.x, y + b.y, z + b.z) }

        public func scale(_ s: Double) -> Vec3 { Vec3(x * s, y * s, z * s) }

        public func length() -> Double { (x * x + y * y + z * z).squareRoot() }

        public func normalize() -> Vec3 {
            let l = length()
            if l == 0 {
                return .zero
            }
            return Vec3(x / l, y / l, z / l)
        }

        public func dot(_ b: Vec3) -> Double { x * b.x + y * b.y + z * b.z }

        public func cross(_ b: Vec3) -> Vec3 {
            Vec3(
                y * b.z - z * b.y,
                z * b.x - x * b.z,
                x * b.y - y * b.x
            )
        }
    }

    public struct Segment: Sendable, Hashable {
        public var start: Vec3
        public var end: Vec3

        public init(start: Vec3, end: Vec3) {
            self.start = start
            self.end = end
        }
    }
}
