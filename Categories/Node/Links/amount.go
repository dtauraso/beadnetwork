package Links

func (p *Peer) amount(m Amount) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.in.Delta = p.in.Delta.Add(m.D)
	p.Changed.Link = true
	return p.shift()
}
