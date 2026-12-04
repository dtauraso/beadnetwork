package Pairs

import (
	"context"
	"fmt"
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const mismatchTolerance = 1e-6

type Change struct {
	ID      string
	Ref     *Links.Ref
	Ins     []Link.Link
	Linked  bool
	Follows string
	Moved   bool
}

type Pairs struct {
	frame        Link.Frame
	places       map[string]Links.Place
	refs         map[string]Links.Ref
	pairs        []Link.Link
	follows      map[string]string
	nodesToPairs chan Change
	trace        trace
	sceneCenter  Link.Vec3
	rows         map[string]int32
	out          *BlobWriter
	centersOut   chan map[string]Link.Vec3
	mesh         *Links.Mesh
	uiToPairs    chan Links.Envelope
	pairsToUI    chan []Link.Link
	seeded       []Link.Link
	started      chan struct{}
	gone         chan struct{}
	file         string
}

func New(seed Links.Seed, sceneRoot, stepRoot string, sceneCenter Link.Vec3, rows map[string]int32, mesh *Links.Mesh) *Pairs {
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
		follows:      map[string]string{},
		nodesToPairs: make(chan Change, Links.InboxDepth),
		trace:        newTrace(sceneRoot),
		sceneCenter:  sceneCenter,
		rows:         rows,
		out:          newBlockWriter(sceneRoot),
		centersOut:   make(chan map[string]Link.Vec3, 1),
		mesh:         mesh,
		uiToPairs:    make(chan Links.Envelope, Links.InboxDepth),
		pairsToUI:    make(chan []Link.Link),
		seeded:       slices.Clone(pairs),
		started:      make(chan struct{}),
		gone:         make(chan struct{}),
		file:         FilePath(stepRoot),
	}
}

func (p *Pairs) Connect(ctx context.Context, from, to string) {
	p.fromUI(ctx, Links.Envelope{To: to, Msg: Links.Connect{From: from}})
}

func (p *Pairs) Disconnect(ctx context.Context, from, to string) {
	p.fromUI(ctx, Links.Envelope{To: to, Msg: Links.Disconnect{From: from}})
}

func (p *Pairs) fromUI(ctx context.Context, e Links.Envelope) {
	select {
	case p.uiToPairs <- e:
	case <-ctx.Done():
	}
}

func (p *Pairs) Read() []Link.Link {
	select {
	case <-p.started:
	default:
		return slices.Clone(p.seeded)
	}
	select {
	case got := <-p.pairsToUI:
		return got
	case <-p.gone:
		return nil
	}
}

func (p *Pairs) pass(ctx context.Context, e Links.Envelope) {
	if c, ok := e.Msg.(Links.Connect); ok {
		if _, known := p.places[c.From]; !known {
			p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s→%s: %s has no place, so the pair is not made", c.From, e.To, c.From), Link.Vec3{})
			return
		}
	}
	p.mesh.Send(ctx, "", e)
}

func (p *Pairs) Inbox() chan<- Change { return p.nodesToPairs }

func (p *Pairs) Centers() <-chan map[string]Link.Vec3 { return p.centersOut }

func (p *Pairs) Vec(l Link.Link) Link.Vec3 {
	return p.frame.LinkVec(l, Links.RefTurn(p.refs[l.From]))
}

func (p *Pairs) pairInto(id string) (int, bool) {
	first, found := 0, false
	for i, l := range p.pairs {
		if l.To != id {
			continue
		}
		if l.Name() == p.follows[id] {
			return i, true
		}
		if !found {
			first, found = i, true
		}
	}
	return first, found
}

func (p *Pairs) take(c Change) {
	turned := false
	if c.Ref != nil {
		turned = Links.RefTurn(*c.Ref) != Links.RefTurn(p.refs[c.ID])
		p.refs[c.ID] = *c.Ref
	}
	if c.Linked {
		p.pairs = append(slices.DeleteFunc(p.pairs, func(l Link.Link) bool { return l.To == c.ID }), c.Ins...)
	}
	p.follows[c.ID] = c.Follows
	if c.Moved {
		p.move(c.ID)
	}
	if !turned {
		return
	}
	for _, l := range slices.Clone(p.pairs) {
		if i, ok := p.pairInto(l.To); ok && l.From == c.ID && p.pairs[i].Name() == l.Name() {
			p.move(l.To)
		}
	}
}

func (p *Pairs) move(id string) {
	i, ok := p.pairInto(id)
	if !ok {
		return
	}
	l := p.pairs[i]
	got, ok := p.PlaceOf(l)
	if !ok {
		p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s: %s has no place", l.Name(), l.From), Link.Vec3{})
		return
	}
	p.places[id] = p.frame.GridNear(got, p.places[id])
	p.trace.breadcrumb("pairs-moved", l.Name(), got)
}

func Place(f Link.Frame, from Links.Place, ref Links.Ref, l Link.Link, near Links.Place) Links.Place {
	return f.GridNear(f.At(from).Add(f.LinkVec(l, Links.RefTurn(ref))), near)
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
