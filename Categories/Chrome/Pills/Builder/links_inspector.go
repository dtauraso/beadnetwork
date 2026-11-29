package Builder

import (
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Board"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/LinksBoard/Fill"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

func stepper(value string, a Act, typed bool) Board.Stepper {
	s := Board.Stepper{Steps: a, Plain: value}
	s.Fit = "-000"
	if typed {
		s.Field = Board.Field{Value: value, Fit: s.Fit, Act: a}
	}
	return s
}

func (m Model) stepCard(step int, l StepLink) *Fill.Card {
	return m.turnCard(step, l)
}

func (m Model) turnCard(step int, l StepLink) *Fill.Card {
	c := &Fill.Card{Heads: [3]string{"this step turns", "one press", "ends at"}}
	act := func(op, k string) Act { return Act{Op: op, Node: l.From, To: l.To, K: k, I: step} }
	through := m.Through(step, Edge{From: l.From, To: l.To})
	for _, a := range axes {
		press := act(OpLinkPress, a.k)
		r := Fill.CardRow{Axis: a.label, A: stepper(signed(a.delta(l)), press, false), B: stepper(itoa(a.times(l)), act(OpIncrement, a.k), true), Total: itoa(*through.At(a.k))}
		r.A.Faded = a.delta(l) == 0
		if a.k == Links.KR {
			m.rRow(c, &r, l, through)
		} else {
			d := boardDial(axisDial(l.D, a.k))
			d.Inc = float32(a.times(l))
			r.Dial = &d
		}
		c.Rows = append(c.Rows, r)
	}
	return c
}

func (m Model) rRow(c *Fill.Card, r *Fill.CardRow, l StepLink, through Links.Ints) {
	start, end := m.rAfter(l.Link, through.R-l.D.R), m.rAfter(l.Link, through.R)
	r.Ruler = &Board.Ruler{Start: float32(start), Delta: float32(end - start), Most: float32(max(start, end)) * 1.25}
	atZero := end <= 0
	r.A.DownDim = atZero
	if atZero {
		c.Foot = "r is at 0, the closest it can go. " + c.Foot
	}
}
