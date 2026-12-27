import Foundation

extension Builder {
    struct Page {
        var items: [Int] = []
        var next = 0

        init(from: Int, _ n: Int, after: (Int) -> Int) {
            var at = from
            while at != 0 && items.count < n {
                items.append(at)
                at = after(at)
            }
            next = at
        }
    }
}

extension Builder.Model {
    func nodePage(from s: Int, _ n: Int) -> Builder.Page {
        let on = s != 0 && r.kind(s) == .node && r[s, Line.nodes.owner] == scene.top
        return Builder.Page(from: on ? s : r[scene.top, Line.nodes.first], n) { r[$0, Line.nodes.after] }
    }}
