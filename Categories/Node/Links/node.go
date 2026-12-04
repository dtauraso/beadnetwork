package Links

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type InCell struct {
	Link Link.Link
	Sum  Link.Angles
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

func (p *Peer) SetGeom(g NodeGeom) { p.geom = g }

func (p *Peer) Round() int { return p.round }

func (p *Peer) Node() Node { return p.node.Clone() }

func (p *Peer) Snap() {
	n := Node{ID: p.ID, Ref: *p.Ref, At: *p.At, Pos: p.Pos(), Selected: p.selected}
	n.Label = n.Pos.Add(Link.Vec3{Y: p.geom.NodeR})
	for i := range p.ins {
		in := &p.ins[i]
		if in.link.Delta.S != p.S {
			in.link.SetS(p.S)
		}
		n.In = append(n.In, InCell{Link: in.link, Sum: p.Frame.Sum(in.link, in.ref)})
	}
	p.node = n
}
