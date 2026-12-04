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

type pairIn struct {
	link Link.Link
	ref  Link.Turn
	at   Link.Vec3
}

type Peer struct {
	ID    string
	S     int
	At    *Place
	Frame Link.Frame
	Ref   *Ref

	ins      []pairIn
	selected string
	follow   string

	out    map[string]bool
	round  int
	point  Link.Vec3
	placed bool
	heard  map[string]int
	held   []any
	geom   NodeGeom
	node   Node

	Changed Changes
}

type Seed struct {
	Frame    Link.Frame
	Places   map[string]Place
	S        int
	Refs     map[string]Ref
	Links    []Link.Link
	Selected map[string]string
	TickMs   int
}

func NewPeer(id string, seed Seed) *Peer {
	at, ref := seed.Places[id], seed.Refs[id]
	p := &Peer{ID: id, S: Link.ShownS(seed.S), At: &at, Ref: &ref, Frame: seed.Frame, placed: true,
		out: map[string]bool{}, heard: map[string]int{}}
	p.Ref.S = p.S
	for _, l := range seed.Links {
		switch {
		case l.To == id && p.pairFrom(l.From) != nil:
			panic(fmt.Sprintf("Links.NewPeer: node %s was seeded with %s twice — there is one pair per sender and receiver, so the scene lists it twice", id, l.Name()))
		case l.To == id:
			c := l
			c.SetS(p.S)
			p.ins = append(p.ins, pairIn{link: c, ref: RefTurn(seed.Refs[l.From]), at: seed.Frame.At(seed.Places[l.From])})
		case l.From == id:
			p.out[l.To] = true
		}
	}
	p.selected = seed.Selected[id]
	p.keepSelected()
	return p
}

func (p *Peer) Ins() []Link.Link {
	out := make([]Link.Link, len(p.ins))
	for i, in := range p.ins {
		out[i] = in.link
	}
	return out
}

func (p *Peer) Selected() string { return p.selected }

func (p *Peer) Pos() Link.Vec3 { return p.Frame.At(*p.At) }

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

func (p *Peer) pairFrom(id string) *pairIn {
	for i := range p.ins {
		if p.ins[i].link.From == id {
			return &p.ins[i]
		}
	}
	return nil
}

func (p *Peer) named(name string) *pairIn {
	for i := range p.ins {
		if p.ins[i].link.Name() == name {
			return &p.ins[i]
		}
	}
	return nil
}

func (p *Peer) keepSelected() {
	if p.named(p.selected) != nil {
		return
	}
	p.selected = ""
	if len(p.ins) > 0 {
		p.selected = p.ins[0].link.Name()
	}
}

func (p *Peer) followed() *pairIn {
	if in := p.named(p.follow); in != nil {
		return in
	}
	if len(p.ins) > 0 {
		return &p.ins[0]
	}
	return nil
}

func (p *Peer) Follows() string {
	if in := p.followed(); in != nil {
		return in.link.Name()
	}
	return ""
}

func (p *Peer) follows(id string) bool {
	in := p.followed()
	return in != nil && in.link.From == id
}

func (p *Peer) vecOf(in *pairIn) Link.Vec3 { return p.Frame.LinkVec(in.link, in.ref) }

func (p *Peer) toEnd(in *pairIn) Link.Vec3 { return in.at.Add(p.vecOf(in)).Sub(p.Pos()) }

func (p *Peer) from(id string) bool { return p.pairFrom(id) != nil }

func (p *Peer) neighbours() []string {
	ids := maps.Clone(p.out)
	for _, in := range p.ins {
		ids[in.link.From] = true
	}
	return slices.Sorted(maps.Keys(ids))
}

func (p *Peer) Handle(msg any) []Envelope {
	switch m := msg.(type) {
	case Amount:
		return p.amount(m)
	case Select:
		p.choose(m)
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
	case Disconnect:
		return p.disconnect(m)
	case Linked:
		p.out[m.From] = true
		p.heard[m.From] = p.round
	case Unlinked:
		delete(p.out, m.From)
	default:
		panic(fmt.Sprintf("Links.Peer.Handle: node %s was handed a %T, which no case takes — every message a node can be sent has a case here, so an unhandled one is a sender naming the wrong thing", p.ID, msg))
	}
	return nil
}
