import Foundation

extension Scenes {
    public struct SceneError: Error, CustomStringConvertible {
        public let description: String
    }

    public static func topSteps(_ doc: Package.Doc) -> [Int] {
        doc.nodes.isEmpty ? doc.numbers([]) : []
    }

    @MainActor
    static func openTop(_ scene: URL, _ r: Records) -> Int {
        let root = Records.root, first = r[root, Line.steps.first]
        if r[root, Line.nodes.first] != 0 || first == 0 {
            return root
        }
        let open = r[root, Field.Step.open]
        if open == 0 || r.kind(open) != .step || r.up(open) != root {
            r[root, Field.Step.open] = first
            return first
        }
        return open
    }
}
