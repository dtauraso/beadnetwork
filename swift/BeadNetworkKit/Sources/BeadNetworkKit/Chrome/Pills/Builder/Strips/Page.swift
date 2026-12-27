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
    }

    func linkPage(from s: Int, _ n: Int) -> Builder.Page {
        Builder.Page(from: exists(s) ? s : headLink, n, after: nextLink)
    }

    var headLink: Int { r[scene.top, Line.held.first] }

    func nextLink(_ l: Int) -> Int { r[l, Line.held.after] }

    func typedLink(_ s: String) -> Int {
        let ends = s.split { "→->, ".contains($0) }.map { node(String($0)) }
        guard let a = ends.first, a != 0 else {
            return 0
        }
        let l = ends.count == 1 ? r[a, Line.out.first] : r.link(from: a, to: ends[1])
        return exists(l) ? l : 0
    }
}
