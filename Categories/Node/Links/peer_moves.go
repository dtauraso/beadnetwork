package Links

func (p *Peer) stepAll(m StepAll) []Envelope {
	shifted := p.shift()
	p.round, p.point, p.placed = m.Round, p.Pos(), p.pickedIn() == nil
	out := shifted
	if p.placed {
		out = append(append(out, p.tell()...), p.movedTo(Vec3{})...)
	}
	held := p.held
	p.held = nil
	for _, h := range held {
		out = append(out, p.Handle(h)...)
	}
	return out
}

func (p *Peer) tell() []Envelope {
	var out []Envelope
	for _, to := range p.neighbours() {
		if p.outPicked[to] {
			out = append(out, Envelope{To: to, Msg: Put{From: p.ID, At: p.Pos(), Round: p.round}})
		}
	}
	return out
}

func (p *Peer) recover(m Put) []Envelope {
	p.senderAt[m.From] = m.At
	l, ok := p.own[m.From]
	if p.placed || !ok || !l.Picked {
		return nil
	}
	p.placed = true
	p.point = p.Pos()
	return append(p.tell(), p.movedTo(Vec3{})...)
}

func (p *Peer) turnedBy(d Vec3) []Envelope {
	out := p.sat(p.step(d))
	p.rebase()
	return out
}

func (p *Peer) step(d Vec3) Vec3 {
	was := p.Pos()
	*p.At = p.Frame.GridNear(was.Add(d), *p.At)
	return p.Pos().Sub(was)
}

func (p *Peer) sat(by Vec3) []Envelope {
	p.Changed.Place = true
	return p.movedTo(by)
}

func (p *Peer) movedTo(by Vec3) []Envelope {
	var out []Envelope
	for _, id := range p.neighbours() {
		out = append(out, Envelope{To: id, Msg: Moved{ID: p.ID, By: by, At: p.Pos(), Round: p.round}})
	}
	return out
}

func (p *Peer) moved(m Moved) []Envelope {
	p.heard[m.ID] = max(p.heard[m.ID], m.Round)
	p.senderAt[m.ID] = m.At
	l, ok := p.own[m.ID]
	if !ok || !l.Picked {
		return nil
	}
	return p.moveBy(p.toEnd(l, m.By))
}

func (p *Peer) shift() []Envelope {
	var d Vec3
	for _, from := range p.order {
		l := p.own[from]
		v := p.vecOf(l)
		if old, ok := p.drawn[from]; ok && l.Picked {
			d = p.toEnd(l, d.Add(v.Sub(old)))
		}
		p.drawn[from] = v
	}
	return p.moveBy(d)
}

func (p *Peer) rebase() {
	for _, from := range p.order {
		p.drawn[from] = p.vecOf(p.own[from])
	}
}

func (p *Peer) moveBy(d Vec3) []Envelope {
	if d.Length() < 1e-12 {
		return nil
	}
	by := p.step(d)
	p.point = p.Pos()
	p.Changed.Place = true
	return p.movedTo(by)
}
