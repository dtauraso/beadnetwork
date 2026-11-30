package Builder

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/StepStore"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type Edge = StepStore.Edge

type Amount = StepStore.Amount

func (m Model) stepPath(step int) []int { return append(StepStore.LevelPath(m.Level), step) }

func (m Model) stepDir(p []int) string { return StepStore.PathDir(m.Root, p) }

func (m *Model) ReadAmounts() {
	m.Amts = map[string]map[Edge]Amount{}
	m.Leaves = nil
	if m.Root == "" {
		return
	}
	m.Leaves = StepStore.Leaves(m.Root, nil)
	for _, p := range m.Leaves {
		m.Amts[StepStore.PathKey(p)] = StepStore.ReadAmounts(m.stepDir(p))
	}
}

func under(p, parent []int) bool {
	return len(p) > len(parent) && slices.Equal(p[:len(parent)], parent)
}

func (m Model) IsParent(p []int) bool {
	for _, l := range m.Leaves {
		if under(l, p) {
			return true
		}
	}
	return false
}

func (m Model) StepIsParent(step int) bool { return m.IsParent(m.stepPath(step)) }

func (m Model) amountAt(p []int, e Edge) Amount {
	if a, ok := m.Amts[StepStore.PathKey(p)][e]; ok {
		return a
	}
	return StepStore.NewAmount()
}

func (m Model) AmountOf(step int, e Edge) (Amount, bool) {
	p := m.stepPath(step)
	if m.IsParent(p) {
		return Amount{}, false
	}
	if _, ok := m.Link(e.From, e.To); !ok {
		return Amount{}, false
	}
	return m.amountAt(p, e), true
}

func (m Model) upTo(shown []int, all bool) [][]int {
	var out [][]int
	for _, l := range m.Leaves {
		c := slices.Compare(l, shown)
		if c < 0 || slices.Equal(l, shown) || (all && under(l, shown)) {
			out = append(out, l)
		}
	}
	return out
}

func (m Model) sumOver(leaves [][]int, e Edge) Axis.Ints {
	var s Axis.Ints
	for _, p := range leaves {
		s = s.Add(m.amountAt(p, e).D)
	}
	return s
}

func (m Model) Through(step int, e Edge) Axis.Ints {
	return m.sumOver(m.upTo(m.stepPath(step), true), e)
}

func (m Model) shownPath() []int { return m.stepPath(m.StepShown()) }

func (m Model) target(e Edge) Axis.Ints {
	return m.sumOver(m.upTo(m.shownPath(), true), e)
}

func (m *Model) sends(want func(Edge) Axis.Ints) []Links.Envelope {
	var out []Links.Envelope
	if m.Sent == nil {
		m.Sent = map[Edge]Axis.Ints{}
	}
	for _, l := range m.allLinks() {
		e := Edge{From: l.From, To: l.To}
		t := want(e)
		if d := t.Sub(m.Sent[e]); !d.Zero() {
			out = append(out, Links.Envelope{To: l.To, Msg: Links.Amount{From: l.From, D: d}})
			m.Sent[e] = t
		}
	}
	return out
}

func (m *Model) Sync() []Links.Envelope { return m.sends(m.target) }

func (m *Model) setAmount(p []int, e Edge, a Amount) error {
	key := StepStore.PathKey(p)
	if m.Amts == nil {
		m.Amts = map[string]map[Edge]Amount{}
	}
	if m.Amts[key] == nil {
		m.Amts[key] = map[Edge]Amount{}
	}
	m.Amts[key][e] = a
	if !slices.ContainsFunc(m.Leaves, func(l []int) bool { return slices.Equal(l, p) }) {
		m.Leaves = append(m.Leaves, slices.Clone(p))
		slices.SortFunc(m.Leaves, slices.Compare)
	}
	if m.Root == "" {
		return nil
	}
	return StepStore.WriteAmount(m.stepDir(p), e, a)
}

func (m *Model) RemoveEdges(drop func(Edge) bool) error {
	for _, p := range m.Leaves {
		for e := range m.Amts[StepStore.PathKey(p)] {
			if !drop(e) {
				continue
			}
			delete(m.Amts[StepStore.PathKey(p)], e)
			if err := StepStore.RemoveAmount(m.stepDir(p), e); err != nil {
				return err
			}
		}
	}
	return nil
}
