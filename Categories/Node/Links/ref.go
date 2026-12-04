package Links

import (
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type SetRef struct {
	K string
	V int
}

func (p *Peer) setRef(m SetRef) {
	if m.K == Axis.Theta {
		p.Ref.Theta = m.V
	} else {
		p.Ref.Phi = m.V
	}
	p.Changed.Ref = true
}
