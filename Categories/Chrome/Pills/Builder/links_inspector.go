package Builder

import (
	"strconv"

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
	c := m.turnCard(step, l)
	if !l.Picked {
		c.Note = "Not picked in this step, so it does not turn. These are the turns it would make; click the row to pick it and change them."
		for i := range c.Rows {
			for _, s := range []*Board.Stepper{&c.Rows[i].A, &c.Rows[i].B} {
				s.Field, s.DownDim, s.UpDim = Board.Field{}, true, true
			}
		}
	}
	return c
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
	base := m.baseR(l.Link)
	start, end := base+float64(through.R-l.D.R), base+float64(through.R)
	fixed := m.FixedR(l.Link)
	r.Ruler = &Board.Ruler{Start: float32(start), Delta: float32(end - start), Most: float32(max(start, end) * 1.25), Fixed: fixed}
	atZero := end < 1e-9
	r.A.DownDim, r.A.UpDim = fixed || atZero, fixed
	if fixed {
		r.Why = "r fixed: " + m.fixedShort(l.Link)
	} else if atZero {
		c.Foot = "r is at 0, the closest it can go. " + c.Foot
	}
}

func (m Model) fixedShort(l Links.Link) string {
	for _, id := range m.ManyIn() {
		if id == l.From || id == l.To {
			return "node " + id + " has " + strconv.Itoa(len(m.linksTo(id))) + " links in"
		}
	}
	return ""
}
