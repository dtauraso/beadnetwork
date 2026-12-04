package Links

import "github.com/dtauraso/beadnetwork/Categories/Node/Link"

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
	if p.in != nil {
		p.in.SetS(m.V)
		p.Changed.Link = true
	}
	return nil
}

func (p *Peer) connect(m Connect) []Envelope {
	if p.from(m.From) || m.From == p.ID {
		return nil
	}
	out := p.unlink()
	p.heard[m.From] = p.round
	p.senderAt = p.Frame.At(m.At)
	p.in, p.inRef = Link.NewLink(m.From, p.ID), Link.Turn{}
	p.in.SetS(p.S)
	p.Changed.Link = true
	return append(out, Envelope{To: m.From, Msg: Linked{From: p.ID}})
}

func (p *Peer) disconnect(m Disconnect) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.Changed.Link = true
	return p.unlink()
}

func (p *Peer) unlink() []Envelope {
	if p.in == nil {
		return nil
	}
	from := p.in.From
	p.in = nil
	return []Envelope{{To: from, Msg: Unlinked{From: p.ID}}}
}
