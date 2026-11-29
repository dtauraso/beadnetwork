package Links

import (
	"fmt"
	"slices"
)

func way(l *Link, all Lock, k string) int {
	if v := *l.Lock.at(k); v != 0 {
		return v
	}
	if v := *all.at(k); v != 0 {
		return v
	}
	return 1
}

func (p *Peer) stepR(l *Link, sign int) {
	if l.Start.R+float64(l.Sum().R+sign*l.Increment.R) < 0 {
		p.Changed.Refused = fmt.Sprintf("%s→%s Δr: r + Δr would be below 0, so Δr stays at %v", l.From, p.ID, l.Delta.R)
		return
	}
	l.Step(KR, sign)
}

func (p *Peer) stepAll(m StepAll) []Envelope {
	l := p.pickedIn()
	if m.From != "" {
		l = p.own[m.From]
	}
	if l != nil {
		fixed := ""
		for _, id := range []string{p.ID, l.From} {
			if fixed == "" && slices.Contains(m.FixedR, id) {
				fixed = id
			}
		}
		if fixed != "" && m.Sign != 0 && (m.K == KBoth || m.K == KR) {
			p.Changed.Refused = fmt.Sprintf("%s→%s Δr: %s has more than one incoming link, so no radius it is part of can change; Δr stays at %v", l.From, p.ID, fixed, l.Delta.R)
		}
		switch m.K {
		case KBoth:
			l.Step(KPhi, m.Sign*way(l, m.LockAll, KPhi))
			l.Step(KTheta, m.Sign*way(l, m.LockAll, KTheta))
			if fixed == "" {
				p.stepR(l, m.Sign*way(l, m.LockAll, KR))
			}
		case KR:
			if fixed == "" {
				p.stepR(l, m.Sign)
			}
		default:
			l.Step(m.K, m.Sign)
		}
		if m.Sign != 0 {
			l.MarkWays()
		}
		p.touched(l.From)
	}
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

func (p *Peer) refit(walk bool) []Envelope {
	p.fitTotals()
	if walk {
		return p.shift()
	}
	p.rebase()
	return nil
}

func (p *Peer) count(was, now *Col) {
	for from, b := range p.grid.Base {
		if in, ok := was.InFrom(from); ok && !was.Counted {
			b = b.Add(in.Link.Delta)
		}
		if in, ok := now.InFrom(from); ok && now.Counted {
			b = b.Sub(in.Link.Delta)
		}
		p.grid.Base[from] = b
	}
	was.Counted, now.Counted = true, false
}
