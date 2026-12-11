import Foundation

public enum BeadAnimation {
    public typealias Vec3 = Vectors.Vec3

    public static let maxInflightBeads = 4096

    public struct Placement: Sendable, Hashable {
        public var steps: Int
        public var slotR: Double
        public var segment: Vectors.Segment
    }

    public struct Shown: Sendable, Hashable {
        public var pos: Vec3
        public var value: Int
    }

    struct Inflight {
        var value: Int
        var slot = 0
        var placement: Placement

        var arrived: Bool { slot >= placement.steps }

        var pos: Vec3 {
            let s = placement.segment
            let dir = s.end.sub(s.start)
            if dir.length() < 1e-9 {
                return s.start
            }
            return s.start.add(dir.normalize().scale(Double(slot) * placement.slotR))
        }
    }

    struct BeadLine {
        let owner: String
        let edge: String
        let target: String
        let targetPort: String
        var inflight: [Inflight] = []

        init(owner: String, edge: String, target: String, targetPort: String) {
            self.owner = owner
            self.edge = edge
            self.target = target
            self.targetPort = targetPort
        }

        mutating func place(_ value: Int, _ p: Placement) {
            inflight.append(Inflight(value: value, placement: p))
            if inflight.count > maxInflightBeads {
                preconditionFailure("BeadAnimation.BeadLine.place: inflight exceeded \(maxInflightBeads) beads on edge \(edge) owned by node \(owner) (-> \(target).\(targetPort)); beads are being placed faster than they cross and deliver — the source is placing faster than this line can carry, which the kind's own cadence (one bead per crossing) should have prevented")
            }
        }

        mutating func step(_ deliver: (Int) -> Void) {
            for i in inflight.indices {
                inflight[i].slot += 1
            }
            while let head = inflight.first, head.arrived {
                deliver(head.value)
                inflight.removeFirst()
            }
        }

        mutating func clear() {
            inflight.removeAll()
        }

        var shown: [Shown] { inflight.map { Shown(pos: $0.pos, value: $0.value) } }
    }
}
