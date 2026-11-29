package Links

import (
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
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
	if m.K == Link.KTheta {
		p.Ref.Theta = m.V
	} else {
		p.Ref.Phi = m.V
	}
	p.Changed.Ref = true
	var out []Envelope
	for _, to := range slices.Sorted(maps.Keys(p.out)) {
		out = append(out, Envelope{To: to, Msg: RefSet{From: p.ID, Ref: Link.RefTurn(*p.Ref)}})
	}
	return out
}

func (p *Peer) refSet(m RefSet) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.inRef = m.Ref
	p.Changed.Link = true
	return p.shift()
}

func (p *Peer) RefOf(id string) Link.Turn {
	if id == p.ID {
		return Link.RefTurn(*p.Ref)
	}
	return p.inRef
}

func (p *Peer) RefVecs() (phi, theta Link.Vec3) {
	return p.Frame.RefVecs(p.S, Link.RefTurn(*p.Ref))
}
