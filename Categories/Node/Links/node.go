package Links

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type InCell struct {
	Link Link.Link
}

type Node struct {
	ID         string
	Ref        Ref
	At         Place
	Pos, Label Link.Vec3
	In         []InCell
	Selected   string
}

type NodeGeom struct {
	NodeR float64
}

func (n Node) Links() []Link.Link {
	out := make([]Link.Link, len(n.In))
	for i, in := range n.In {
		out[i] = in.Link
	}
	return out
}

func (n Node) InFrom(from string) (InCell, bool) {
	for _, in := range n.In {
		if in.Link.From == from {
			return in, true
		}
	}
	return InCell{}, false
}

func (n Node) Clone() Node {
	n.In = slices.Clone(n.In)
	return n
}

type Shown struct {
	At         Place
	Pos, Label Link.Vec3
}

func ShownAt(f Link.Frame, at Place, g NodeGeom) Shown {
	pos := f.At(at)
	return Shown{At: at, Pos: pos, Label: pos.Add(Link.Vec3{Y: g.NodeR})}
}

func (p *Peer) Node() Node { return p.node.Clone() }

func (p *Peer) Snap(shown Shown) {
	n := Node{ID: p.ID, Ref: *p.Ref, At: shown.At, Pos: shown.Pos, Label: shown.Label, Selected: p.selected}
	for i := range p.ins {
		if p.ins[i].Delta.S != p.S {
			p.ins[i].SetS(p.S)
		}
		n.In = append(n.In, InCell{Link: p.ins[i]})
	}
	p.node = n
}
