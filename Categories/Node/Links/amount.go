package Links

import "fmt"

func (p *Peer) amount(m Amount) {
	in := p.named(m.Pair)
	if in == nil {
		return
	}
	next := in.Delta.Add(m.D)
	if next.R < 0 {
		p.Changed.Refused = fmt.Sprintf("%s r: adding %+d would take r below 0, so it stays at %v", m.Pair, m.D.R, in.Dir().R)
		return
	}
	in.Delta = next
	p.follow = m.Pair
	p.Changed.Link, p.Changed.Moved = true, true
}
