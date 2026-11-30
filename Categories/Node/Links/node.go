package Links

import "github.com/dtauraso/beadnetwork/Categories/Node/Link"

type InCell struct {
	Link Link.Link
	Sum  Link.Angles
}

type Node struct {
	ID         string
	Ref        Ref
	At         Place
	Pos, Label Link.Vec3
	In         *InCell
}

type NodeGeom struct {
	NodeR float64
}

func (n Node) Links() []Link.Link {
	if n.In == nil {
		return nil
	}
	return []Link.Link{n.In.Link}
}

func (n Node) InFrom(from string) (InCell, bool) {
	if n.In == nil || n.In.Link.From != from {
		return InCell{}, false
	}
	return *n.In, true
}

func (n Node) Clone() Node {
	if n.In != nil {
		in := *n.In
		n.In = &in
	}
	return n
}

func (p *Peer) SetGeom(g NodeGeom) { p.geom = g }

func (p *Peer) Round() int { return p.round }

func (p *Peer) Node() Node { return p.node.Clone() }

func (p *Peer) Snap() {
	n := Node{ID: p.ID, Ref: *p.Ref, At: *p.At, Pos: p.Pos()}
	n.Label = n.Pos.Add(Link.Vec3{Y: p.geom.NodeR})
	if l := p.in; l != nil {
		if l.Delta.S != p.S {
			l.SetS(p.S)
		}
		n.In = &InCell{Link: *l, Sum: p.Frame.Sum(*l, p.inRef)}
	}
	p.node = n
}
