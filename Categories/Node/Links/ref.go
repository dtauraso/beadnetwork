package Links

import (
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type SetRef struct {
	K string
	V int
}

type RefSet struct {
	From string
	Ref  Link.Turn
}

func (p *Peer) setRef(m SetRef) []Envelope {
	if m.K == Axis.Theta {
		p.Ref.Theta = m.V
	} else {
		p.Ref.Phi = m.V
	}
	p.Changed.Ref = true
	var out []Envelope
	for _, to := range slices.Sorted(maps.Keys(p.out)) {
		out = append(out, Envelope{To: to, Msg: RefSet{From: p.ID, Ref: RefTurn(*p.Ref)}})
	}
	return out
}

func (p *Peer) refSet(m RefSet) []Envelope {
	in := p.pairFrom(m.From)
	if in == nil {
		return nil
	}
	in.ref = m.Ref
	p.Changed.Link = true
	if !p.follows(m.From) {
		return nil
	}
	return p.shift()
}

func (p *Peer) RefVecs() (phi, theta Link.Vec3) {
	return p.Frame.RefVecs(p.S, RefTurn(*p.Ref))
}
