import Foundation

extension Package {
    static func nodeDir(_ base: URL, _ id: String) -> URL {
        base.appending(path: dirNodes, directoryHint: .isDirectory).appending(path: id, directoryHint: .isDirectory)
    }

    static func stepDir(_ base: URL, _ n: Int) -> URL {
        base.appending(path: dirSteps, directoryHint: .isDirectory).appending(path: String(n), directoryHint: .isDirectory)
    }

    static func json(_ name: String) -> String { name + ".json" }

    static func amountName(_ a: AmountFile) -> String { a.from + "To" + a.to }
}
