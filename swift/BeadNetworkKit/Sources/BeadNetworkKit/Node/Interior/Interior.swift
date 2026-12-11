import Foundation

public enum Interior {
    public typealias Vec3 = Vectors.Vec3

    public static let beadR = 5.0
    public static let torusTubeFrac = 0.12
    public static let beadGap = 0.2
    public static let torusOuterR = beadR * (1 + torusTubeFrac)
    public static let slot = torusOuterR + beadGap / 2

    public struct Slot: Sendable, Hashable {
        public var offset: Vec3
        public var value: Int
    }

    public static func slotOffset(_ row: Int, _ col: Int) -> Vec3 {
        let pitch = 2 * slot
        return Vec3((Double(col) - 0.5) * pitch, (0.5 - Double(row)) * pitch, 0)
    }

    public static func grid(working: [Int], backup: [Int]) -> [Slot] {
        var out: [Slot] = []
        for (row, slice) in [backup, working].enumerated() {
            for col in 0..<min(2, slice.count) {
                out.append(Slot(offset: slotOffset(row, col), value: slice[col]))
            }
        }
        return out
    }

    public static func held(_ v: Int) -> [Slot] {
        v == NodeKind.noValue ? [] : [Slot(offset: .zero, value: v)]
    }

    public static func inputs(left: Int?, right: Int?) -> [Slot] {
        var out: [Slot] = []
        if let l = left, l != NodeKind.noValue {
            out.append(Slot(offset: Vec3(-slot, 0, 0), value: l))
        }
        if let r = right, r != NodeKind.noValue {
            out.append(Slot(offset: Vec3(slot, 0, 0), value: r))
        }
        return out
    }
}
