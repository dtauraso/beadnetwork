package Link

import (
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

type Angles struct{ Phi, Theta, R float64 }

type Sum struct{ Phi, Theta, R, S int }

func (d Sum) per() int { return max(1, d.S) }

func (d Sum) Angles() Angles {
	f := float64(d.per())
	return Angles{Phi: float64(d.Phi) / f, Theta: float64(d.Theta) / f, R: float64(d.R) / f}
}

func (d Sum) Add(a Axis.Ints) Sum {
	p := d.per()
	return Sum{Phi: d.Phi + a.Phi*p, Theta: d.Theta + a.Theta*p, R: d.R + a.R*p, S: d.S}
}

func (d *Sum) Rescale(to int) {
	from, to := d.per(), max(1, to)
	d.Phi, d.Theta, d.R, d.S = d.Phi*to/from, d.Theta*to/from, d.R*to/from, to
}

type Link struct {
	From, To string
	Delta    Sum
}

func NewLink(from, to string) *Link {
	return &Link{From: from, To: to, Delta: Sum{R: 2, S: 1}}
}

func (l *Link) Name() string { return l.From + "→" + l.To }

func (l *Link) Dir() Angles {
	d := l.Delta.Angles()
	return Angles{Phi: Wrap(1, d.Phi), Theta: Wrap(1, d.Theta), R: d.R}
}

func ShownS(s int) int { return max(1, s) }

func (l *Link) SetS(s int) { l.Delta.Rescale(s) }

func (d Sum) Drawn() (int, Angles) {
	p := d.per()
	return p, Angles{Phi: float64(d.Phi), Theta: float64(d.Theta), R: float64(d.R) / float64(p)}
}
