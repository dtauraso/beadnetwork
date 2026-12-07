package LinksBoard

import (
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Board"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/LinksBoard/Fill"
)

const (
	lrowH    = 26
	lindent  = 22
	miniPx   = 20
	dotPx    = 8
	cardFitW = 240
)

func (k *col) node(n Fill.Node) {
	k.rule(k.y-1, Board.Hair)
	for _, lk := range n.Links {
		k.link(lk)
	}
}

func (k *col) link(lk Fill.Link) {
	l := k.l
	row := Rect{X: k.x + 1, Y: k.y, W: k.w - 2, H: lrowH}
	switch {
	case lk.Open:
		l.Add(Board.Mark{Kind: Board.KBox, R: row, Clip: k.clip, Fill: Board.On, Alpha: 1})
		l.Add(Board.Mark{Kind: Board.KBox, R: Rect{X: row.X, Y: row.Y, W: 2, H: lrowH}, Clip: k.clip, Fill: Board.Accent, Alpha: 1})
	case lk.Hot:
		l.Add(Board.Mark{Kind: Board.KBox, R: row, Clip: k.clip, Fill: Board.On, Alpha: 0.6})
	}
	l.Spot(row, k.clip, Sheet.Cell{Act: lk.Fold}, Sheet.PartBody)
	x := k.x + lindent + dotPx + 6
	mid := k.y + lrowH/2
	if lk.Selected {
		l.Add(Board.Mark{Kind: Board.KCircle, R: Rect{X: k.x + lindent, Y: mid - dotPx/2, W: dotPx, H: dotPx}, Clip: k.clip, Fill: Board.Accent, Alpha: 1})
	}
	x += l.Text(x, k.y, lrowH, k.clip, lk.Label, Board.Px, Board.Ink, false, Board.Left) + 6
	l.Dial(Rect{X: x, Y: mid - miniPx/2, W: miniPx, H: miniPx}, k.clip, lk.Dial)
	l.Text(k.x+k.w-cpad, k.y, lrowH, k.clip, lk.Sum, 12, Board.Mute, false, Board.Right)
	k.y += lrowH
	if lk.Card != nil {
		cx, cw := k.x+lindent, k.w-lindent-cpad
		if cw < max(cardFitW, cardW(*lk.Card)) {
			cx, cw = k.x+cpad, k.w-2*cpad
		}
		k.y += card(l, k.clip, cx, k.y, cw, *lk.Card) + 6
	}
}
