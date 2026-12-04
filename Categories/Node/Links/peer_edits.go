package Links

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

func (p *Peer) setS(m SetS) {
	if m.V < 1 {
		return
	}
	p.Changed.S = true
	if p.Ref.S != m.V {
		p.Ref.S = m.V
		p.Changed.Ref = true
	}
	if m.V == p.S {
		return
	}
	p.S = m.V
	for i := range p.ins {
		p.ins[i].SetS(m.V)
		p.Changed.Link = true
	}
}

func (p *Peer) connect(m Connect) {
	if p.from(m.From) || m.From == p.ID {
		return
	}
	l := Link.NewLink(m.From, p.ID)
	l.SetS(p.S)
	p.ins = append(p.ins, *l)
	p.keepSelected()
	p.Changed.Link = true
}

func (p *Peer) disconnect(m Disconnect) {
	if !p.from(m.From) {
		return
	}
	p.ins = slices.DeleteFunc(p.ins, func(in Link.Link) bool { return in.From == m.From })
	p.keepSelected()
	p.Changed.Link = true
}

func (p *Peer) choose(m Select) {
	if m.Name == p.selected {
		return
	}
	if p.named(m.Name) == nil {
		p.Changed.Refused = p.ID + " has no pair in named " + m.Name + ", so " + p.selected + " stays selected"
		return
	}
	p.selected = m.Name
	p.Changed.Link = true
}
