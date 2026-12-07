package Links

import (
	"fmt"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type Changes struct {
	Moved   bool
	S       bool
	Ref     bool
	Link    bool
	Refused string
}

type Peer struct {
	ID  string
	S   int
	Ref *Ref

	ins      []Link.Link
	selected string
	follow   string
	node     Node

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
	ref := seed.Refs[id]
	p := &Peer{ID: id, S: Link.ShownS(seed.S), Ref: &ref}
	p.Ref.S = p.S
	for _, l := range seed.Links {
		if l.To != id {
			continue
		}
		if p.pairFrom(l.From) != nil {
			panic(fmt.Sprintf("Links.NewPeer: node %s was seeded with %s twice — there is one pair per sender and receiver, so the scene lists it twice", id, l.Name()))
		}
		c := l
		c.SetS(p.S)
		p.ins = append(p.ins, c)
	}
	p.selected = seed.Selected[id]
	p.keepSelected()
	return p
}

func (p *Peer) Ins() []Link.Link { return slices.Clone(p.ins) }

func (p *Peer) Selected() string { return p.selected }

func (p *Peer) TakeChanges() Changes {
	c := p.Changed
	p.Changed = Changes{}
	return c
}

func (p *Peer) pairFrom(id string) *Link.Link {
	for i := range p.ins {
		if p.ins[i].From == id {
			return &p.ins[i]
		}
	}
	return nil
}

func (p *Peer) named(name string) *Link.Link {
	for i := range p.ins {
		if p.ins[i].Name() == name {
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
		p.selected = p.ins[0].Name()
	}
}

func (p *Peer) Follows() string {
	if in := p.named(p.follow); in != nil {
		return in.Name()
	}
	if len(p.ins) > 0 {
		return p.ins[0].Name()
	}
	return ""
}

func (p *Peer) from(id string) bool { return p.pairFrom(id) != nil }

func (p *Peer) Handle(msg any) {
	switch m := msg.(type) {
	case Amount:
		p.amount(m)
	case Select:
		p.choose(m)
	case SetS:
		p.setS(m)
	case SetRef:
		p.setRef(m)
	case Connect:
		p.connect(m)
	case Disconnect:
		p.disconnect(m)
	default:
		panic(fmt.Sprintf("Links.Peer.Handle: node %s was handed a %T, which no case takes — every message a node can be sent has a case here, so an unhandled one is a sender naming the wrong thing", p.ID, msg))
	}
}
