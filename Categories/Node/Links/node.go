package Links

import (
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type InCell struct {
	Link Link.Link
	Sum  Link.Angles
}

type OutCell struct {
	Link       Link.Link
	Sum        Link.Angles
	Start, End Link.Vec3
	Steps      int
}

type Node struct {
	ID         string
	Ref        Link.Ref
	At         Link.Place
	Pos, Label Link.Vec3
	In         *InCell
	Out        []OutCell
}

type NodeGeom struct {
	NodeR     float64
	LineSteps func(dist float64) int
}

type OutLink struct {
	Link Link.Link
	At   Link.Place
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
	n.Out = slices.Clone(n.Out)
	return n
}

func (p *Peer) SetGeom(g NodeGeom) { p.geom = g }

func (p *Peer) Round() int { return p.round }

func (p *Peer) Node() Node { return p.node.Clone() }

func (p *Peer) Snap() []Envelope {
	n := Node{ID: p.ID, Ref: *p.Ref, At: *p.At, Pos: p.Pos()}
	n.Label = n.Pos.Add(Link.Vec3{Y: p.geom.NodeR})
	var out []Envelope
	if l := p.in; l != nil {
		if l.Delta.S != p.S {
			l.SetS(p.S)
		}
		n.In = &InCell{Link: *l, Sum: p.Frame.Sum(*l, p.inRef)}
		m := OutLink{Link: *l, At: *p.At}
		if p.sent == nil || *p.sent != m {
			p.sent = &m
			out = append(out, Envelope{To: l.From, Msg: m})
		}
	}
	for _, to := range slices.Sorted(maps.Keys(p.out)) {
		o, ok := p.outs[to]
		if !ok {
			o.Link = Link.Link{From: p.ID, To: to}
		}
		o.Start = n.Pos
		o.Sum = p.Frame.Sum(o.Link, Link.RefTurn(*p.Ref))
		if p.geom.LineSteps != nil {
			o.Steps = p.geom.LineSteps(o.End.Sub(o.Start).Length())
		}
		n.Out = append(n.Out, o)
	}
	p.node = n
	return out
}

func (p *Peer) outLink(m OutLink) {
	o := p.outs[m.Link.To]
	o.Link, o.End = m.Link, p.Frame.At(m.At)
	p.outs[m.Link.To] = o
}
