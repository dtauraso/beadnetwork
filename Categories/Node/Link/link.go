package Link

import (
	"math"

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

func LegacyTicks(v float64, s int) int { return int(math.Round(v * float64(max(1, s)))) }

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

func Measure(f Frame, was Angles, p, t Vec3) Angles {
	const s = 1
	was = Angles{Phi: Wrap(s, was.Phi), Theta: Wrap(s, was.Theta), R: was.R}
	v := t.Sub(p)
	n := v.Length()
	tick := 2 * math.Pi / float64(TurnTicks*s)
	if n < 1e-9 {
		return Angles{Phi: was.Phi, Theta: was.Theta}
	}
	side := math.Hypot(v.X, v.Z)
	phi := math.Atan2(side, v.Y) / tick
	theta := was.Theta
	if side >= 1e-9*n {
		theta = math.Atan2(v.Z, v.X) / tick
	}
	gap := func(a, b float64) float64 {
		d := Wrap(s, a-b)
		return math.Min(d, float64(TurnTicks*s)-d)
	}
	nearer := func(c, b Angles) bool {
		if dt := gap(c.Theta, was.Theta) - gap(b.Theta, was.Theta); math.Abs(dt) > 1e-9 {
			return dt < 0
		}
		return gap(c.Phi, was.Phi) < gap(b.Phi, was.Phi)
	}
	half := float64(TurnTicks) * s / 2
	best := Angles{Phi: phi, Theta: theta}
	for _, c := range []Angles{{Phi: -phi, Theta: theta + half}, {Phi: theta, Theta: theta}, {Phi: theta + half, Theta: theta + half}} {
		d := f.Vec(s, Angles{Phi: c.Phi, Theta: c.Theta, R: n / f.Rho}).Sub(v)
		if d.Length() < 1e-6*n && nearer(c, best) {
			best = c
		}
	}
	return Angles{Phi: Wrap(s, best.Phi), Theta: Wrap(s, best.Theta), R: n / f.Rho}
}
