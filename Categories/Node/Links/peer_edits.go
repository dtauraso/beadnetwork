package Links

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
	p.heard[m.From] = p.round
	p.senderAt = p.Frame.At(m.At)
	p.in, p.inRef, p.play, p.sent = NewLink(m.From, p.ID), Turn{}, Play{}, nil
	p.in.SetS(p.S)
	p.Changed.Link = true
	return []Envelope{{To: m.From, Msg: Linked{From: p.ID}}}
}
