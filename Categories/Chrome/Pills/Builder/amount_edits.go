package Builder

import (
	"fmt"
	"math"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/StepStore"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type StepLink struct {
	Link.Link
	D, Inc Axis.Ints
}

func (m Model) stepLink(e StepEdge) (StepLink, bool) {
	l, ok := m.Link(e.From, e.To)
	if !ok {
		return StepLink{}, false
	}
	a, ok := m.AmountOf(e.Step, Edge{From: e.From, To: e.To})
	if !ok {
		return StepLink{}, false
	}
	return StepLink{Link: l, D: a.D, Inc: a.Inc}, true
}

func IsAmountEdit(a Act) bool {
	return a.I > 0 && (a.Op == OpLinkPress || a.Op == OpIncrement)
}

type HeadEdit = Links.Envelope

func (m Model) refuseStep(step int) string {
	return fmt.Sprintf("step %d holds inner steps, so it holds no amounts of its own; open an inner step to change them", step)
}
func (m Model) name(step int, e Edge) string {
	return fmt.Sprintf("step %d %s→%s", step, e.From, e.To)
}

func (m *Model) AmountEdit(a Act, sign int, typed *float64) (string, error) {
	step, e := a.I, Edge{From: a.Node, To: a.To}
	cur, ok := m.AmountOf(step, e)
	if !ok {
		return m.refuseStep(step), nil
	}
	p := m.stepPath(step)
	name := m.name(step, e)
	switch a.Op {
	case OpLinkPress:
		if sign == 0 {
			sign = a.Sign
		}
		m.press(e, &cur, a.K, sign)
	case OpIncrement:
		if refused := incEdit(&cur, a.K, sign, typed, name); refused != "" {
			return refused, nil
		}
	}
	m.ShownStep, m.StepClosed = step, false
	return "", m.setAmount(p, e, cur)
}

func incEdit(a *Amount, k string, sign int, typed *float64, name string) string {
	inc := *a.Inc.At(k)
	v := inc + sign
	if typed != nil {
		if *typed != math.Trunc(*typed) {
			return fmt.Sprintf("%s nΔ %v: not a whole number, so it stays at %d", name, *typed, inc)
		}
		v = int(*typed)
	}
	if k == Axis.R && v <= 0 {
		return fmt.Sprintf("%s nΔr %d: it must stay above 0, so it stays at %d", name, v, inc)
	}
	*a.Inc.At(k) = v
	return ""
}

func way(all StepStore.Lock, k string) int {
	if v := *all.At(k); v != 0 {
		return v
	}
	return 1
}

func (m *Model) headEdit(step int, op, k string, sign int, locks StepStore.Lock) (string, error) {
	if sign == 0 {
		return "", nil
	}
	if m.StepIsParent(step) {
		return m.refuseStep(step), nil
	}
	p := m.stepPath(step)
	refused := ""
	for _, e := range m.stepActive(step) {
		edge := Edge{From: e.From, To: e.To}
		a := m.amountAt(p, edge)
		name := m.name(step, edge)
		switch op {
		case OpAllInc:
			if r := incEdit(&a, k, sign, nil, name); r != "" {
				refused = r
			}
		default:
			switch k {
			case Links.KBoth:
				m.press(edge, &a, Axis.Phi, sign*way(locks, Axis.Phi))
				m.press(edge, &a, Axis.Theta, sign*way(locks, Axis.Theta))
				m.press(edge, &a, Axis.R, sign*way(locks, Axis.R))
			default:
				m.press(edge, &a, k, sign)
			}
		}
		if err := m.setAmount(p, edge, a); err != nil {
			return refused, err
		}
	}
	m.ShownStep, m.StepClosed = step, false
	return refused, nil
}
