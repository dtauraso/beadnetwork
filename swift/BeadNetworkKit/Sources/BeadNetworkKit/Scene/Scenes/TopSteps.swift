import Foundation

extension Scenes {
    static let keyOpenStep = "openStep"

    public struct SceneError: Error, CustomStringConvertible {
        public let description: String
    }

    public static func topSteps(_ doc: Package.Doc) -> [Int] {
        doc.nodes.isEmpty ? doc.numbers([]) : []
    }

    public static func openStepPath(_ scene: URL, top: Int = 0) -> [Int] {
        let raw = ViewState.string(scene, top > 0 ? "\(keyOpenStep).\(top)" : keyOpenStep) ?? ""
        return StepStore.parsePath(raw)
    }

    public static func writeOpenStep(_ scene: URL, _ path: [Int], top: Int = 0) {
        ViewState.set(scene, top > 0 ? "\(keyOpenStep).\(top)" : keyOpenStep, StepStore.pathKey(path))
    }

    public static func openTopStep(_ scene: URL, _ doc: Package.Doc) -> Int {
        let tops = topSteps(doc)
        guard let first = tops.first else { return 0 }
        if let p = openStepPath(scene).first, tops.contains(p) {
            return p
        }
        return first
    }
}
