package Links

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type InCell struct {
	Link Link.Link
}

type Node struct {
	ID       string
	Ref      Ref
	In       []InCell
	Selected string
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

func (p *Peer) Node() Node { return p.node.Clone() }

func (p *Peer) Snap() {
	n := Node{ID: p.ID, Ref: *p.Ref, Selected: p.selected}
	for i := range p.ins {
		if p.ins[i].Delta.S != p.S {
			p.ins[i].SetS(p.S)
		}
		n.In = append(n.In, InCell{Link: p.ins[i]})
	}
	p.node = n
}
