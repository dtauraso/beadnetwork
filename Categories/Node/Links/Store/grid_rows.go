package Store

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

type row[T any] struct {
	name  string
	isInt bool
	getI  func(t T) int64
	setI  func(t *T, v int64)
	getF  func(t T) float64
	setF  func(t *T, v float64)
}

func intRow[T any](name string, at func(t *T) *int) row[T] {
	return row[T]{name: name, isInt: true,
		getI: func(t T) int64 { return int64(*at(&t)) },
		setI: func(t *T, v int64) { *at(t) = int(v) }}
}

func b2i(b bool) int64 {
	if b {
		return 1
	}
	return 0
}

var linkRows = []row[Link.Link]{
	intRow("s", func(l *Link.Link) *int { return &l.Delta.S }),
	intRow(RowDeltaPhi, func(l *Link.Link) *int { return &l.Delta.Phi }),
	intRow("θ Δ tick", func(l *Link.Link) *int { return &l.Delta.Theta }),
	intRow(RowDeltaR, func(l *Link.Link) *int { return &l.Delta.R }),
}

const (
	RowDeltaPhi = "φ Δ tick"
	RowDeltaR   = "r Δ tick"
)

var nodeRows = []row[Col]{
	intRow("ref Δφ", func(c *Col) *int { return &c.Ref.Phi }),
	intRow("ref Δθ", func(c *Col) *int { return &c.Ref.Theta }),
	intRow("ref s", func(c *Col) *int { return &c.Ref.S }),
}
