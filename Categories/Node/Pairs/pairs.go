package Pairs

import (
	"fmt"
	"maps"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const mismatchTolerance = 1e-6

type Change struct {
	ID    string
	Ref   *Links.Ref
	In    *Link.Link
	Moved bool
	At    Links.Place
}

type Pairs struct {
	frame        Link.Frame
	places       map[string]Links.Place
	refs         map[string]Links.Ref
	pairs        []Link.Link
	nodesToPairs chan Change
	trace        trace
	sceneCenter  Link.Vec3
	rows         map[string]int32
	out          *BlobWriter
	centersOut   chan map[string]Link.Vec3
}

func New(seed Links.Seed, sceneRoot string, sceneCenter Link.Vec3, rows map[string]int32) *Pairs {
	s := Link.ShownS(seed.S)
	pairs := make([]Link.Link, len(seed.Links))
	for i, l := range seed.Links {
		pairs[i] = Link.Normalized(l, s)
	}
	refs := maps.Clone(seed.Refs)
	for id, r := range refs {
		r.S = s
		refs[id] = r
	}
	return &Pairs{
		frame:        seed.Frame,
		places:       maps.Clone(seed.Places),
		refs:         refs,
		pairs:        pairs,
		nodesToPairs: make(chan Change, Links.InboxDepth),
		trace:        newTrace(sceneRoot),
		sceneCenter:  sceneCenter,
		rows:         rows,
		out:          newBlockWriter(sceneRoot),
		centersOut:   make(chan map[string]Link.Vec3, 1),
	}
}

func (p *Pairs) Inbox() chan<- Change { return p.nodesToPairs }

func (p *Pairs) Centers() <-chan map[string]Link.Vec3 { return p.centersOut }

func (p *Pairs) Vec(l Link.Link) Link.Vec3 {
	return p.frame.LinkVec(l, Links.RefTurn(p.refs[l.From]))
}

func (p *Pairs) pairInto(id string) (int, bool) {
	for i, l := range p.pairs {
		if l.To == id {
			return i, true
		}
	}
	return 0, false
}

func (p *Pairs) take(c Change) {
	if c.Ref != nil {
		p.refs[c.ID] = *c.Ref
	}
	if c.In != nil {
		if i, ok := p.pairInto(c.ID); ok {
			p.pairs[i] = *c.In
		} else {
			p.pairs = append(p.pairs, *c.In)
		}
	}
	if c.Moved {
		p.move(c.ID, c.At)
	}
}

func (p *Pairs) move(id string, nodeAt Links.Place) {
	i, ok := p.pairInto(id)
	if !ok {
		p.places[id] = nodeAt
		return
	}
	l := p.pairs[i]
	got, ok := p.PlaceOf(l)
	if !ok {
		p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s: %s has no place", l.Name(), l.From), Link.Vec3{})
		return
	}
	p.places[id] = p.frame.GridNear(got, p.places[id])
	at := p.frame.At(nodeAt)
	if d := got.Sub(at); d.Length() > mismatchTolerance {
		p.trace.breadcrumb("pairs-place-mismatch", fmt.Sprintf("%s moved: pairs=%+v node=%+v", l.Name(), got, at), d)
		return
	}
	p.trace.breadcrumb("pairs-moved", l.Name(), got)
}

func (p *Pairs) PlaceOf(l Link.Link) (Link.Vec3, bool) {
	a, ok := p.places[l.From]
	if !ok {
		return Link.Vec3{}, false
	}
	return p.frame.At(a).Add(p.Vec(l)), true
}

func (p *Pairs) check() {
	p.trace.breadcrumb("pairs-loaded", fmt.Sprintf("pairs=%d places=%d", len(p.pairs), len(p.places)), Link.Vec3{})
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
