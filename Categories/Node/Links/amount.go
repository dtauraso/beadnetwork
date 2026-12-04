package Links

func (p *Peer) amount(m Amount) {
	in := p.named(m.Pair)
	if in == nil {
		return
	}
	in.Delta = in.Delta.Add(m.D)
	p.follow = m.Pair
	p.Changed.Link, p.Changed.Moved = true, true
}
