import Foundation
import BeadNetworkKit

func num(_ x: Double) -> String {
    String(format: "%.6f", abs(x) < 5e-7 ? 0 : x)
}

func fail(_ msg: String, _ code: Int32) -> Never {
    FileHandle.standardError.write(Data((msg + "\n").utf8))
    exit(code)
}

let usage = """
usage: ReadScene [-json] <scene dir> [top step ...]

Prints the values a scene's top steps are saved as: the frame, each node's
place, and each link's Δ, with the x, y, z the app makes from them. Run it
before and after pressing a button and diff the two.

-json prints only the saved values, none of the computed ones.
"""

var args = Array(CommandLine.arguments.dropFirst())
let asJSON = args.first == "-json"
if asJSON {
    args.removeFirst()
}
guard let rootArg = args.first else {
    fail(usage, 2)
}
let root = URL(filePath: rootArg, directoryHint: .isDirectory)
var steps = Scenes.topSteps(root)
if args.count > 1 {
    steps = args.dropFirst().map { a in
        guard let k = Int(a) else { fail("ReadScene: step \"\(a)\" is not a number", 2) }
        return k
    }
}
let stepRoots: [(Int, URL)] = steps.isEmpty ? [(0, Scenes.nodesRoot(root))] : steps.map { ($0, Scenes.topStepDir(root, $0)) }

struct JSONAngles: Encodable {
    let phi, theta, r: Double
}

struct JSONNode: Encodable {
    let id: String
    let place: JSONAngles?
}

struct JSONLink: Encodable {
    let from, to: String
    let delta: JSONAngles
    let s: Int
}

struct JSONStep: Encodable {
    let step: Int
    let name: String
    let s: Int
    let rho, constantR: Double
    let maxIndexPhi, maxIndexTheta: Int
    let nodes: [JSONNode]
    let links: [JSONLink]
}

func pairsLines(_ dir: URL, _ seed: Links.Seed) -> String {
    let f: Pairs.File
    do {
        guard let got = try Pairs.readFile(Pairs.filePath(dir)) else { return "  pairs.bin  (none)\n" }
        f = got
    } catch {
        return "  pairs.bin  \(error)\n"
    }
    var s = "  pairs.bin  \(f.places.count) places, \(f.pairs.count) pairs\n"
    for id in f.places.keys.sorted() where seed.places[id] == nil {
        s += "    place \(id.padding(toLength: 3, withPad: " ", startingAt: 0)) has no node in this step\n"
    }
    for l in f.pairs {
        let note = seed.links.contains(l) ? "same as node.bin" : "differs from node.bin"
        s += "    pair \(l.name)  Δ φ=\(l.delta.phi) θ=\(l.delta.theta) r=\(l.delta.r) s=\(l.delta.s)   \(note)\n"
    }
    return s
}

var out = ""
var json: [JSONStep] = []
var status: Int32 = 0
for (k, dir) in stepRoots {
    do {
        let spec = try Topology.loadTree(root, step: dir)
        let s = Scalar.load(Scenes.sFilePath(dir), 1, 1)
        let seed = try Topology.linkSeed(spec, s: s, tickMs: clock.msPerTick)
        let f = seed.frame
        let name = Files.read(dir.appending(path: StepStore.fileStepName), as: String.self) ?? ""
        if asJSON {
            json.append(JSONStep(
                step: k, name: name, s: seed.s, rho: f.rho, constantR: f.cr, maxIndexPhi: f.tphi, maxIndexTheta: f.ttheta,
                nodes: spec.nodes.map { n in JSONNode(id: n.id, place: seed.places[n.id].map { JSONAngles(phi: $0.phi, theta: $0.theta, r: $0.r) }) },
                links: spec.links.map { l in JSONLink(from: l.from, to: l.to, delta: JSONAngles(phi: Double(l.delta.phi), theta: Double(l.delta.theta), r: Double(l.delta.r)), s: l.delta.s) }
            ))
            continue
        }
        out += "step \(k)  \"\(name)\"\n"
        out += "  frame  rho=\(num(f.rho))  constant-r=\(num(f.cr))  max-index-phi=\(f.tphi)  max-index-theta=\(f.ttheta)  s=\(seed.s)  turn=12·s ticks\n"
        for n in spec.nodes {
            guard let p = seed.places[n.id] else {
                out += "  node \(n.id.padding(toLength: 3, withPad: " ", startingAt: 0)) (no place)\n"
                continue
            }
            let v = f.at(p)
            out += "  node \(n.id.padding(toLength: 3, withPad: " ", startingAt: 0)) place φ=\(num(p.phi)) θ=\(num(p.theta)) r=\(num(p.r))   x=\(num(v.x)) y=\(num(v.y)) z=\(num(v.z))\n"
        }
        out += pairsLines(dir, seed)
        for l in spec.links {
            let d = l.dir()
            let v = f.vec(1, d)
            out += "  link \(l.from)→\(l.to)  Δ sum φ=\(l.delta.phi) θ=\(l.delta.theta) r=\(l.delta.r) ticks s=\(l.delta.s)   direction φ=\(num(d.phi)) θ=\(num(d.theta)) r=\(num(d.r))   vector x=\(num(v.x)) y=\(num(v.y)) z=\(num(v.z))\n"
            if let from = seed.places[l.from], let to = seed.places[l.to] {
                let end = f.at(from).add(v)
                let got = f.at(to)
                out += "           \(l.from) + vector = x=\(num(end.x)) y=\(num(end.y)) z=\(num(end.z))   node \(l.to) is at x=\(num(got.x)) y=\(num(got.y)) z=\(num(got.z))\n"
            }
        }
        out += "\n"
    } catch {
        FileHandle.standardError.write(Data("ReadScene: step \(k): \(error)\n".utf8))
        status = 1
    }
}
if asJSON {
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    if let data = try? enc.encode(json) {
        out = String(decoding: data, as: UTF8.self) + "\n"
    }
}
FileHandle.standardOutput.write(Data(out.utf8))
exit(status)
