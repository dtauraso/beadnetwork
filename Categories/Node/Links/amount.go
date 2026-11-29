package Links

func (p *Peer) amount(m Amount) []Envelope {
	l, ok := p.own[m.From]
	if !ok {
		return nil
	}
	l.Delta = l.Delta.Add(m.D)
	l.MarkWays(m.D)
	p.touched(m.From)
	l.Moving, l.Part = Ints{}, 0
	if !l.Picked {
		p.drawn[m.From] = p.vecOf(l)
		return nil
	}
	if m.Play {
		l.Moving = Ints{Phi: m.D.Phi, Theta: m.D.Theta, R: m.D.R}
	}
	return p.shift()
}

func (p *Peer) playPart(m PlayPart) []Envelope {
	l, ok := p.own[m.From]
	if !ok {
		return nil
	}
	of := max(1, m.Of)
	l.Part = float64(min(m.Press, of)) / float64(of)
	if m.Press >= of {
		l.Moving, l.Part = Ints{}, 0
	}
	p.touched(m.From)
	return p.shift()
}
