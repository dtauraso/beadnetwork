package Links

func (p *Peer) amount(m Amount) []Envelope {
	in := p.named(m.Pair)
	if in == nil {
		return nil
	}
	in.link.Delta = in.link.Delta.Add(m.D)
	p.follow = m.Pair
	p.Changed.Link = true
	return p.shift()
}
