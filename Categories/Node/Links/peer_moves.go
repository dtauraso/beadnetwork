package Links

import "github.com/dtauraso/beadnetwork/Categories/Node/Link"

func (p *Peer) stepAll(m StepAll) []Envelope {
	shifted := p.shift()
	p.round, p.point, p.placed = m.Round, p.Pos(), p.in == nil
	out := shifted
	if p.placed {
		out = append(append(out, p.tell()...), p.movedTo(Link.Vec3{})...)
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
		if p.out[to] {
			out = append(out, Envelope{To: to, Msg: Put{From: p.ID, At: p.Pos(), Round: p.round}})
		}
	}
	return out
}

func (p *Peer) recover(m Put) []Envelope {
	if !p.from(m.From) {
		return nil
	}
	p.senderAt = m.At
	if p.placed {
		return nil
	}
	p.placed = true
	p.point = p.Pos()
	return append(p.tell(), p.movedTo(Link.Vec3{})...)
}

func (p *Peer) step(d Link.Vec3) Link.Vec3 {
	was := p.Pos()
	*p.At = p.Frame.GridNear(was.Add(d), *p.At)
	return p.Pos().Sub(was)
}

func (p *Peer) movedTo(by Link.Vec3) []Envelope {
	var out []Envelope
	for _, id := range p.neighbours() {
		out = append(out, Envelope{To: id, Msg: Moved{ID: p.ID, By: by, At: p.Pos(), Round: p.round}})
	}
	return out
}

func (p *Peer) moved(m Moved) []Envelope {
	p.heard[m.ID] = max(p.heard[m.ID], m.Round)
	if p.from(m.ID) {
		p.senderAt = m.At
	}
	return nil
}

func (p *Peer) shift() []Envelope {
	if p.in == nil {
		return nil
	}
	return p.moveBy(p.toEnd())
}

func (p *Peer) moveBy(d Link.Vec3) []Envelope {
	if d.Length() < 1e-12 {
		return nil
	}
	by := p.step(d)
	p.point = p.Pos()
	p.Changed.Place = true
	return p.movedTo(by)
}
