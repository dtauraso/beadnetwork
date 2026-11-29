package Links

import (
	"fmt"
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type Changes struct {
	Place   bool
	S       bool
	Ref     bool
	Link    bool
	Refused string
}

type Peer struct {
	ID    string
	S     int
	At    *Link.Place
	Frame Link.Frame
	Ref   *Link.Ref

	in       *Link.Link
	inRef    Link.Turn
	senderAt Link.Vec3
	sent     *OutLink

	out    map[string]bool
	round  int
	point  Link.Vec3
	placed bool
	heard  map[string]int
	held   []any
	geom   NodeGeom
	outs   map[string]OutCell
	node   Node

	Changed Changes
}

type Seed struct {
	Frame  Link.Frame
	Places map[string]Link.Place
	S      int
	Refs   map[string]Link.Ref
	Links  []Link.Link
	TickMs int
}

func NewPeer(id string, seed Seed) *Peer {
	at, ref := seed.Places[id], seed.Refs[id]
	p := &Peer{ID: id, S: Link.ShownS(seed.S), At: &at, Ref: &ref, Frame: seed.Frame, placed: true,
		out: map[string]bool{}, heard: map[string]int{}, outs: map[string]OutCell{}}
	p.Ref.S = p.S
	for _, l := range seed.Links {
		switch {
		case l.To == id && p.in != nil:
			panic(fmt.Sprintf("Links.NewPeer: node %s was seeded with %s and %s — a node holds one link in, so a scene that stores two into one node was written before that and needs migrating to one", id, p.in.Name(), l.Name()))
		case l.To == id:
			c := l
			c.SetS(p.S)
			p.in = &c
			p.senderAt = seed.Frame.At(seed.Places[l.From])
			p.inRef = Link.RefTurn(seed.Refs[l.From])
		case l.From == id:
			p.out[l.To] = true
		}
	}
	return p
}

func (p *Peer) In() (Link.Link, bool) {
	if p.in == nil {
		return Link.Link{}, false
	}
	return *p.in, true
}

func (p *Peer) Pos() Link.Vec3 { return p.Frame.At(*p.At) }

func (p *Peer) outVec(to string) Link.Vec3 {
	if o, ok := p.outs[to]; ok {
		return p.Frame.LinkVec(o.Link, Link.RefTurn(*p.Ref))
	}
	return Link.Vec3{}
}

func (p *Peer) Offset() Link.Vec3 { return Link.Vec3{}.Sub(p.vecOf()) }

func (p *Peer) InRef() Link.Turn { return p.inRef }

func (p *Peer) OutVecs() []Link.Vec3 {
	var vecs []Link.Vec3
	for _, to := range slices.Sorted(maps.Keys(p.out)) {
		vecs = append(vecs, p.outVec(to))
	}
	return vecs
}

func (p *Peer) Outs() map[string]bool { return maps.Clone(p.out) }

func (p *Peer) TakeChanges() Changes {
	c := p.Changed
	p.Changed = Changes{}
	return c
}

func (p *Peer) Ready() bool {
	if !p.placed || len(p.held) > 0 {
		return false
	}
	for _, id := range p.neighbours() {
		if p.heard[id] != p.round {
			return false
		}
	}
	return true
}

func (p *Peer) vecOf() Link.Vec3 { return p.Frame.LinkVec(*p.in, p.inRef) }

func (p *Peer) toEnd() Link.Vec3 { return p.senderAt.Add(p.vecOf()).Sub(p.Pos()) }

func (p *Peer) from(id string) bool { return p.in != nil && p.in.From == id }

func (p *Peer) neighbours() []string {
	ids := maps.Clone(p.out)
	if p.in != nil {
		ids[p.in.From] = true
	}
	return slices.Sorted(maps.Keys(ids))
}

func (p *Peer) Handle(msg any) []Envelope {
	switch m := msg.(type) {
	case Amount:
		return p.amount(m)
	case OutLink:
		p.outLink(m)
	case StepAll:
		return p.stepAll(m)
	case Put:
		if m.Round > p.round {
			p.held = append(p.held, m)
			return nil
		}
		return p.recover(m)
	case Moved:
		return p.moved(m)
	case SetS:
		return p.setS(m)
	case SetRef:
		return p.setRef(m)
	case RefSet:
		return p.refSet(m)
	case Connect:
		return p.connect(m)
	case Linked:
		p.out[m.From] = true
		p.heard[m.From] = p.round
	default:
		panic(fmt.Sprintf("Links.Peer.Handle: node %s was handed a %T, which no case takes — every message a node can be sent has a case here, so an unhandled one is a sender naming the wrong thing", p.ID, msg))
	}
	return nil
}
