package Store

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type OldStart struct {
	Phi, Theta int
	R          float64
	S          int
}

type OldLink struct {
	Start OldStart
	D     Axis.Ints
	Inc   Axis.Ints
}

func (g OldGrid) ShownOld() map[string]OldLink {
	for i, c := range g.Cols {
		if c.Step == g.Shown {
			return g.Old[i]
		}
	}
	if len(g.Old) > 0 {
		return g.Old[0]
	}
	return map[string]OldLink{}
}

func (s OldStart) per() int { return max(1, s.S) }

func (s *OldStart) Less(d Axis.Ints) {
	p := s.per()
	s.Phi = Link.WrapTicks(p, s.Phi-d.Phi*p)
	s.Theta = Link.WrapTicks(p, s.Theta-d.Theta*p)
	s.R -= float64(d.R)
}

func signedTicks(s, v int) int {
	if v < 0 {
		return Link.WrapTicks(s, Link.TurnTicks*s/2-v)
	}
	return Link.WrapTicks(s, v)
}

func (o OldLink) Sum() Link.Sum {
	p := o.Start.per()
	return Link.Sum{
		Phi:   signedTicks(p, o.Start.Phi) + o.D.Phi*p,
		Theta: signedTicks(p, o.Start.Theta) + o.D.Theta*p,
		R:     Link.LegacyTicks(o.Start.R, p) + o.D.R*p,
		S:     o.Start.S,
	}
}

var oldLinkRows = []row[OldLink]{
	intRow(RowPhiTick, func(o *OldLink) *int { return &o.Start.Phi }),
	intRow(RowThetaTick, func(o *OldLink) *int { return &o.Start.Theta }),
	floatRow("r start", func(o *OldLink) *float64 { return &o.Start.R }),
	intRow("s", func(o *OldLink) *int { return &o.Start.S }),
	intRow("φ Δ", func(o *OldLink) *int { return &o.D.Phi }),
	intRow("θ Δ", func(o *OldLink) *int { return &o.D.Theta }),
	intRow("r Δ", func(o *OldLink) *int { return &o.D.R }),
	intRow("φ nΔ", func(o *OldLink) *int { return &o.Inc.Phi }),
	intRow("θ nΔ", func(o *OldLink) *int { return &o.Inc.Theta }),
	intRow("r nΔ", func(o *OldLink) *int { return &o.Inc.R }),
}

func oldLinkOf(vs map[string]GridRow, i int) OldLink {
	var o OldLink
	for _, r := range oldLinkRows {
		r.put(&o, at(vs, r.name, i))
	}
	if _, ok := vs[RowPhiTick]; !ok {
		o.Start.Phi = Link.LegacyTicks(at(vs, rowPhiOld, i).F, o.Start.S)
		o.Start.Theta = Link.LegacyTicks(at(vs, rowThetaOld, i).F, o.Start.S)
	}
	o.D.S, o.Inc.S = o.Start.S, o.Start.S
	return o
}
