import Foundation
import BeadNetworkKit

func fail(_ msg: String) -> Never {
    FileHandle.standardError.write(Data((msg + "\n").utf8))
    exit(1)
}

let usage = """
usage: ConvertScene <old scene dir> <new package dir ending .scene>

Reads a scene saved in the old folder of .bin files with the app's readers,
writes it as one package of JSON files, reads the package back, and fails
unless what it read is what it wrote.
"""

let args = Array(CommandLine.arguments.dropFirst())
guard args.count == 2 else {
    fail(usage)
}
let old = URL(filePath: args[0], directoryHint: .isDirectory)
let out = URL(filePath: args[1], directoryHint: .isDirectory)
guard out.pathExtension == Package.ext else {
    fail("ConvertScene: \(out.path) does not end in .\(Package.ext)")
}
do {
    let doc = try Package.convert(old)
    try Package.write(out, doc)
    let back = try Package.read(out)
    guard back == doc else {
        fail("ConvertScene: \(out.path) reads back as something other than what was written")
    }
    let steps = doc.steps.count
    let nodes = doc.nodes.count + doc.steps.values.reduce(0) { $0 + $1.nodes.count }
    print("\(old.lastPathComponent) -> \(out.lastPathComponent): \(nodes) nodes, \(steps) top steps")
} catch {
    fail("ConvertScene: \(old.path): \(error)")
}
