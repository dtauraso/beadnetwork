import Foundation

struct InputNode: Kind {
    static let ports: [(name: String, dir: NodeKind.Dir)] = [("OutCadence", .out), ("ToExcitatory", .out), ("FeedbackIn", .in)]

    let initList: [Int]
    let repeats: Bool
    var working: [Int]
    var backup: [Int]
    var emitted = 0
    var lastFire: Int64?
    var awaiting = false

    init(_ data: Topology.KindData) {
        initList = data.initList
        repeats = data.repeats
        working = data.initList
        backup = data.initList
    }

    static func cadenceTicks(_ steps: Int) -> Int64 {
        max(Int64(Double(steps) * Double(lattice.pulsesPerSlot)), 1)
    }

    mutating func popEnd() -> Int {
        let v = working.removeLast()
        if working.isEmpty {
            working = backup
            backup = initList
        }
        return v
    }

    func broadcast(_ v: Int, _ ports: BeadAnimation.Ports) {
        ports.place("OutCadence", v)
        ports.place("ToExcitatory", v)
    }

    func show(_ ports: BeadAnimation.Ports) {
        ports.show(Interior.grid(working: working, backup: backup))
    }

    mutating func step(_ tick: Int64, _ ports: inout BeadAnimation.Ports) {
        if initList.isEmpty {
            return
        }
        if ports.wired("FeedbackIn") {
            feedbackRing(&ports)
            return
        }
        let cadence = Self.cadenceTicks(ports.steps(ports.wired("OutCadence") ? "OutCadence" : "ToExcitatory"))
        let last = lastFire ?? (tick - cadence)
        lastFire = last
        guard (repeats || emitted < initList.count) && tick - last >= cadence else {
            return
        }
        let v = popEnd()
        show(ports)
        broadcast(v, ports)
        lastFire = tick
        emitted += 1
    }

    mutating func feedbackRing(_ ports: inout BeadAnimation.Ports) {
        if !awaiting {
            if working.isEmpty {
                working = backup
                backup = initList
                show(ports)
            }
            broadcast(working[working.count - 1], ports)
            awaiting = true
        }
        guard let s = ports.recv("FeedbackIn") else {
            return
        }
        awaiting = false
        if s != 1 {
            return
        }
        working.removeLast()
        if working.isEmpty {
            working = backup
            backup = initList
        }
        show(ports)
    }
}
