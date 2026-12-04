package Pairs

import (
	"fmt"
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const mismatchTolerance = 1e-6

type Pairs struct {
	frame  Link.Frame
	s      int
	places map[string]Links.Place
	refs   map[string]Links.Ref
	pairs  []Link.Link
	trace  trace
}

func New(seed Links.Seed, sceneRoot string) *Pairs {
	return &Pairs{
		frame:  seed.Frame,
		s:      Link.ShownS(seed.S),
		places: maps.Clone(seed.Places),
		refs:   maps.Clone(seed.Refs),
		pairs:  slices.Clone(seed.Links),
		trace:  newTrace(sceneRoot),
	}
}

func (p *Pairs) Vec(l Link.Link) Link.Vec3 {
	return p.frame.LinkVec(Link.Normalized(l, p.s), Links.RefTurn(p.refs[l.From]))
}

func (p *Pairs) PlaceOf(l Link.Link) (Link.Vec3, bool) {
	a, ok := p.places[l.From]
	if !ok {
		return Link.Vec3{}, false
	}
	return p.frame.At(a).Add(p.Vec(l)), true
}

func (p *Pairs) check() {
	p.trace.breadcrumb("pairs-loaded", fmt.Sprintf("pairs=%d places=%d s=%d", len(p.pairs), len(p.places), p.s), Link.Vec3{})
	for _, l := range p.pairs {
		got, ok := p.PlaceOf(l)
		if !ok {
			p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s: %s has no place", l.Name(), l.From), Link.Vec3{})
			continue
		}
		b, ok := p.places[l.To]
		if !ok {
			p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s: %s has no place", l.Name(), l.To), Link.Vec3{})
			continue
		}
		at := p.frame.At(b)
		if d := got.Sub(at); d.Length() > mismatchTolerance {
			p.trace.breadcrumb("pairs-place-mismatch", fmt.Sprintf("%s: pairs=%+v node=%+v", l.Name(), got, at), d)
		}
	}
}
