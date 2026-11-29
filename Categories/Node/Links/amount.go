package Links

func (p *Peer) amount(m Amount) []Envelope {
	l, ok := p.own[m.From]
	if !ok {
		return nil
	}
	l.Delta = l.Delta.Add(m.D)
	p.touched(m.From)
	delete(p.plays, m.From)
	if !l.Picked {
		p.drawn[m.From] = p.vecOf(l)
		return nil
	}
	if m.Play {
		p.plays[m.From] = Play{D: Ints{Phi: m.D.Phi, Theta: m.D.Theta, R: m.D.R}}
	}
	return p.shift()
}

func (p *Peer) playPart(m PlayPart) []Envelope {
	if _, ok := p.own[m.From]; !ok {
		return nil
	}
	of := max(1, m.Of)
	if m.Press >= of {
		delete(p.plays, m.From)
	} else {
		pl := p.plays[m.From]
		pl.Part = float64(m.Press) / float64(of)
		p.plays[m.From] = pl
	}
	p.touched(m.From)
	return p.shift()
}
