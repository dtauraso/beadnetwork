package Links

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

func (p *Peer) setS(m SetS) []Envelope {
	if m.V < 1 {
		return nil
	}
	p.Changed.S = true
	if p.Ref.S != m.V {
		p.Ref.S = m.V
		p.Changed.Ref = true
	}
	if m.V == p.S {
		return nil
	}
	p.S = m.V
	for i := range p.ins {
		p.ins[i].link.SetS(m.V)
		p.Changed.Link = true
	}
	return nil
}

func (p *Peer) connect(m Connect) []Envelope {
	if p.from(m.From) || m.From == p.ID {
		return nil
	}
	p.heard[m.From] = p.round
	l := Link.NewLink(m.From, p.ID)
	l.SetS(p.S)
	p.ins = append(p.ins, pairIn{link: *l, at: p.Frame.At(m.At)})
	p.keepSelected()
	p.Changed.Link = true
	return []Envelope{{To: m.From, Msg: Linked{From: p.ID}}}
}

func (p *Peer) disconnect(m Disconnect) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.ins = slices.DeleteFunc(p.ins, func(in pairIn) bool { return in.link.From == m.From })
	p.keepSelected()
	p.Changed.Link = true
	return []Envelope{{To: m.From, Msg: Unlinked{From: p.ID}}}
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
