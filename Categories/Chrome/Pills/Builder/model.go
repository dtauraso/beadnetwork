package Builder

import (
	"context"
	"fmt"
	"math"
	"slices"
	"strconv"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/StepStore"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type (
	Cell  = Sheet.Cell
	Act   = Sheet.Act
	Pill  = Sheet.Pill
	Group = Sheet.Group

	Step    = StepStore.Step
	StepRow = StepStore.StepRow
	LockOn  = StepStore.LockOn
)

var (
	Text    = Sheet.Text
	LitText = Sheet.LitText
	Button  = Sheet.Button
	Field   = Sheet.Field
)

type PairsDesk interface {
	Read() []Link.Link
	Places() map[string]Links.Place
	Connect(ctx context.Context, from, to string)
	Disconnect(ctx context.Context, from, to string)
}

type Model struct {
	Nodes   []string
	Read    func(id string) Links.Node
	Pairs   PairsDesk
	Frame   Link.Frame
	S       int
	Refused string

	StepStore.Disk

	Amts      map[string]map[Edge]Amount
	Leaves    [][]int
	Sent      map[Edge]Axis.Ints
	Play      *Play
	Folder    *FolderRun
	CardsOpen map[StepEdge]bool
	CardSX    map[StepEdge]float32

	ShownStep   int
	StepClosed  bool
	NetworkOpen bool
	NewOpen     bool
	New         NewNode
	TreeSY      float32
	TreeW       float32
	splitX0     float32
	Splitting   bool
	StepsOpen   map[StepNode]bool
	FramePop    bool
	FrameDraft  map[string]float64
	Hot         Act
	Menu        Act
	Pressed     Act
	Scene       string
	OpenTop     int
	Tree        []StepRow
	TreeFind    string

	TickMs  int
	Now     int64
	Timings map[string]NodeTiming
}

func (m Model) On() bool { return len(m.Nodes) > 0 }

func (m *Model) SeedSent() {
	if m.Sent == nil {
		m.Sent = map[Edge]Axis.Ints{}
	}
	pairs := m.allLinks()
	for e := range m.Sent {
		if !slices.ContainsFunc(pairs, func(l Link.Link) bool { return l.From == e.From && l.To == e.To }) {
			delete(m.Sent, e)
		}
	}
	for _, l := range pairs {
		e := Edge{From: l.From, To: l.To}
		if _, ok := m.Sent[e]; !ok {
			m.Sent[e] = m.target(e)
		}
	}
}

func (m Model) Node(id string) Links.Node {
	if m.Read == nil {
		return Links.Node{}
	}
	return m.Read(id)
}

func (m Model) Places() map[string]Links.Place {
	if m.Pairs == nil {
		return nil
	}
	return m.Pairs.Places()
}

func (m Model) Link(from, to string) (Link.Link, bool) {
	for _, l := range m.allLinks() {
		if l.From == from && l.To == to {
			return l, true
		}
	}
	return Link.Link{}, false
}

func (m Model) RefOf(id string) Link.Turn { return Links.RefTurn(m.Node(id).Ref) }

func (m Model) SceneS() int { return max(1, m.S) }

func Pills(m Model) []Pill {
	if !m.On() {
		return nil
	}
	return []Pill{LinksPill(m)}
}

func Num(v float64) string {
	if math.Abs(v) < 5e-4 {
		v = 0
	}
	if v == math.Trunc(v) {
		return strconv.Itoa(int(v))
	}
	return strconv.FormatFloat(math.Round(v*100)/100, 'f', 2, 64)
}

type NodeTiming struct {
	H int64
}

func (m *Model) TakeTiming(t Links.Timing) {
	if m.Timings == nil {
		m.Timings = map[string]NodeTiming{}
	}
	m.Timings[t.ID] = NodeTiming{H: t.H}
}

func (m Model) Behind() int {
	b := 0
	for _, id := range m.Nodes {
		if t, ok := m.Timings[id]; !ok || t.H < m.Now-1 {
			b++
		}
	}
	return b
}

func (m Model) TimeKey() string {
	return fmt.Sprintf("%d|%d", m.Now, m.Behind())
}
