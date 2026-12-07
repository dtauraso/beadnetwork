package Builder

import (
	"fmt"
	"os"
	"path/filepath"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet/Scalar"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/StepStore"
)

const OpIncrement = "increment"

const (
	OpAllBoth      = "all-both"
	OpAllLock      = "all-lock"
	OpAllLockCycle = "all-lock-cycle"
	OpAllLocks     = "all-locks"
	OpAllInc       = "all-increment"
)

const (
	OpStepFold   = "step-fold"
	FileStepOpen = "open.bin"
)

func (m Model) StepOpen(step int) bool {
	if on, ok := m.StepsOpen[StepNode{step, m.Level}]; ok {
		return on
	}
	return step == m.StepShown()
}

func (m *Model) setStepOpen(step int, on bool) {
	if m.StepsOpen == nil {
		m.StepsOpen = map[StepNode]bool{}
	}
	m.StepsOpen[StepNode{step, m.Level}] = on
	if m.Root != "" && step > 0 {
		v := int32(0)
		if on {
			v = 1
		}
		if err := Scalar.Write(filepath.Join(StepStore.StepDir(m.Lvl(), step), FileStepOpen), v); err != nil {
			fmt.Fprintf(os.Stderr, "step_picks: step %d open: %v\n", step, err)
		}
	}
}

type EdgeState struct {
	From, To string
	Open     bool
}

func (m Model) EdgeStates() []EdgeState {
	step := m.StepShown()
	if m.NetworkOpen || step <= 0 {
		return nil
	}
	var out []EdgeState
	for _, l := range m.allLinks() {
		e := StepEdge{step, l.From, l.To}
		if _, ok := m.stepLink(e); !ok {
			continue
		}
		out = append(out, EdgeState{From: l.From, To: l.To, Open: m.StepOpen(step) && m.CardOpen(e)})
	}
	return out
}

func (m *Model) readStepsOpen() {
	if m.StepsOpen == nil {
		m.StepsOpen = map[StepNode]bool{}
	}
	for _, n := range m.Numbers() {
		if v := Scalar.Load(filepath.Join(StepStore.StepDir(m.Lvl(), n), FileStepOpen), -1, 0); v >= 0 {
			m.StepsOpen[StepNode{n, m.Level}] = v == 1
		}
	}
}

func (m *Model) ToggleStepFold(step int) { m.setStepOpen(step, !m.StepOpen(step)) }

type StepEdge struct {
	Step     int
	From, To string
}

const OpCardFold = "card-fold"

func (m Model) CardOpen(e StepEdge) bool {
	if on, ok := m.CardsOpen[e]; ok || e.Step != 0 {
		return on
	}
	_, has := m.Link(e.From, e.To)
	return has
}

func (m *Model) ToggleCard(a Act) {
	e := StepEdge{a.I, a.Node, a.To}
	open := m.CardOpen(e)
	if m.CardsOpen == nil {
		m.CardsOpen = map[StepEdge]bool{}
	}
	m.CardsOpen[e] = !open
}

func (m Model) StepShown() int {
	ns := m.Numbers()
	if slices.Contains(ns, m.ShownStep) {
		return m.ShownStep
	}
	if m.ShownStep > ns[len(ns)-1] {
		return ns[len(ns)-1]
	}
	return ns[0]
}

func (m *Model) ShowStep(a Act, sign int) {
	was := m.StepShown()
	if _, ok := m.StepsOpen[StepNode{was, m.Level}]; !ok && was > 0 {
		m.setStepOpen(was, m.StepOpen(was))
	}
	if sign == 0 {
		if a.I == was && !m.StepClosed {
			m.StepClosed = true
			return
		}
		m.ShownStep, m.StepClosed = a.I, false
		m.ShownStep = m.StepShown()
		if m.ShownStep > 0 {
			m.setStepOpen(m.ShownStep, true)
		}
		return
	}
	ns := m.Numbers()
	i := slices.Index(ns, was)
	m.ShownStep = ns[min(max(i+sign, 0), len(ns)-1)]
}
