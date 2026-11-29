package Builder

import (
	"math"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Board"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/LinksBoard/Fill"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const (
	OpNodeRef    = "node-ref"
	OpConnect    = "connect"
	OpDisconnect = "disconnect"
)

func netData(m Model) *Fill.Net {
	n := &Fill.Net{IDs: m.Nodes}
	for _, id := range m.Nodes {
		c := m.Frame.At(m.Node(id).At)
		ref := m.Node(id).Ref
		n.Nodes = append(n.Nodes, Fill.NetNode{ID: id, X: float32(c.X), Y: float32(c.Y),
			Phi:   stepper(itoa(ref.Phi), Act{Op: OpNodeRef, Node: id, K: Links.KPhi}, true),
			Theta: stepper(itoa(ref.Theta), Act{Op: OpNodeRef, Node: id, K: Links.KTheta}, true)})
		var row []Fill.NetCell
		for _, to := range m.Nodes {
			l, has := m.Link(id, to)
			cell := Fill.NetCell{Self: to == id, Linked: has, Picked: has && l.Picked, Act: Act{Op: OpConnect, Node: id, To: to}}
			if has {
				cell.Act.Op = OpDisconnect
			}
			row = append(row, cell)
		}
		n.Cells = append(n.Cells, row)
	}
	return n
}

const OpCardScroll = "card-scroll"

func (m Model) scrollCard(c *Fill.Card, e StepEdge) {
	if c == nil {
		return
	}
	c.Scroll, c.SX = Act{Op: OpCardScroll, Node: e.From, To: e.To, I: e.Step}, m.CardSX[e]
}

func (m *Model) CardWheel(pl Sheet.Layout, x, y, dx, dy float64) bool {
	if math.Abs(dx) <= math.Abs(dy) {
		return false
	}
	for _, p := range pl.Pills {
		l, ok := p.Board.(*Board.Laid)
		if !ok {
			continue
		}
		for _, s := range l.Spots {
			a := s.Cell.Act
			if a.Op != OpCardScroll || !l.In(s, x, y) {
				continue
			}
			e := StepEdge{a.I, a.Node, a.To}
			if m.CardSX == nil {
				m.CardSX = map[StepEdge]float32{}
			}
			m.CardSX[e] = Board.Clamp(m.CardSX[e]+float32(dx), float32(a.Sign))
			return true
		}
	}
	return false
}

type axis struct{ label, k string }

func (a axis) delta(s StepLink) int { return *s.D.At(a.k) }

func (a axis) times(s StepLink) int { return *s.Increment.At(a.k) }

var axes = []axis{{"φ", Links.KPhi}, {"θ", Links.KTheta}, {"r", Links.KR}}
