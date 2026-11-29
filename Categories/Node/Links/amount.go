package Links

func (p *Peer) amount(m Amount) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.in.Delta = p.in.Delta.Add(m.D)
	p.Changed.Link = true
	p.play = Play{}
	if m.Play {
		p.play = Play{D: Ints{Phi: m.D.Phi, Theta: m.D.Theta, R: m.D.R}}
	}
	return p.shift()
}

func (p *Peer) playPart(m PlayPart) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	of := max(1, m.Of)
	if m.Press >= of {
		p.play = Play{}
	} else {
		p.play.Part = float64(m.Press) / float64(of)
	}
	p.Changed.Link = true
	return p.shift()
}
