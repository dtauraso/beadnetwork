import Foundation
import os

extension Pairs {
    static let mismatchTolerance = 1e-6
    static let log = Logger(subsystem: "BeadNetwork", category: "Pairs")

    public struct State: Sendable {
        public let frame: Link.Frame
        public internal(set) var places: [String: Links.Place]
        public internal(set) var refs: [String: Links.Ref]
        public internal(set) var pairs: [Link.Link]
        var follows: [String: String] = [:]
        public let seeded: [Link.Link]
        public let seededAt: [String: Links.Place]
        public var keepsCrumbs = false
        var crumbs: [(label: String, text: String)] = []

        public init(seed: Links.Seed) {
            let s = Link.shownS(seed.s)
            let pairs = seed.links.map { Link.normalized($0, s) }
            frame = seed.frame
            places = seed.places
            refs = seed.refs.mapValues { var r = $0; r.s = s; return r }
            self.pairs = pairs
            seeded = pairs
            seededAt = seed.places
        }

        public func vec(_ l: Link.Link) -> Link.Vec3 {
            frame.linkVec(l, Links.refTurn(refs[l.from] ?? Links.Ref()))
        }

        func pairInto(_ id: String) -> Int? {
            var first: Int?
            for (i, l) in pairs.enumerated() where l.to == id {
                if l.name == follows[id] ?? "" {
                    return i
                }
                if first == nil {
                    first = i
                }
            }
            return first
        }

        public mutating func take(_ c: Change) {
            var turned = false
            if let ref = c.ref {
                turned = Links.refTurn(ref) != Links.refTurn(refs[c.id] ?? Links.Ref())
                refs[c.id] = ref
            }
            if c.linked {
                pairs = pairs.filter { $0.to != c.id } + c.ins
            }
            follows[c.id] = c.follows
            if c.moved {
                move(c.id)
            }
            guard turned else {
                return
            }
            for l in pairs where l.from == c.id {
                if let i = pairInto(l.to), pairs[i].name == l.name {
                    move(l.to)
                }
            }
        }

        mutating func move(_ id: String) {
            guard let i = pairInto(id) else {
                return
            }
            let l = pairs[i]
            guard let got = placeOf(l) else {
                breadcrumb("pairs-no-place", "\(l.name): \(l.from) has no place")
                return
            }
            places[id] = frame.gridNear(got, places[id] ?? Links.Place())
            breadcrumb("pairs-moved", l.name, got)
        }

        public func placeOf(_ l: Link.Link) -> Link.Vec3? {
            guard let a = places[l.from] else {
                return nil
            }
            return frame.at(a).add(vec(l))
        }

        public mutating func check() {
            breadcrumb("pairs-loaded", "pairs=\(pairs.count) places=\(places.count)")
            for l in pairs {
                guard let got = placeOf(l) else {
                    breadcrumb("pairs-no-place", "\(l.name): \(l.from) has no place")
                    continue
                }
                guard let b = places[l.to] else {
                    breadcrumb("pairs-no-place", "\(l.name): \(l.to) has no place")
                    continue
                }
                let at = frame.at(b)
                let d = got.sub(at)
                if d.length() > mismatchTolerance {
                    breadcrumb("pairs-place-mismatch", "\(l.name): pairs=\(goV(got)) node=\(goV(at))", d)
                }
            }
        }

        public mutating func takeCrumbs() -> [(label: String, text: String)] {
            defer { crumbs = [] }
            return crumbs
        }

        mutating func breadcrumb(_ label: String, _ text: String, _ v: Link.Vec3 = .zero) {
            if keepsCrumbs {
                crumbs.append((label, text))
            }
            Pairs.log.debug("\(label, privacy: .public): \(text, privacy: .public) (\(v.x), \(v.y), \(v.z))")
        }

        func goV(_ v: Link.Vec3) -> String { "{X:\(v.x) Y:\(v.y) Z:\(v.z)}" }
    }
}
