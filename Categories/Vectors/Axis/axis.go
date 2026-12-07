package Axis

const (
	Phi   = "phi"
	Theta = "theta"
	R     = "r"
)

type Ints struct{ Phi, Theta, R, S int }

func (a Ints) Add(b Ints) Ints {
	return Ints{Phi: a.Phi + b.Phi, Theta: a.Theta + b.Theta, R: a.R + b.R, S: a.S}
}

func (a Ints) Sub(b Ints) Ints { return a.Add(Ints{Phi: -b.Phi, Theta: -b.Theta, R: -b.R}) }

func (a Ints) Zero() bool { return a.Phi == 0 && a.Theta == 0 && a.R == 0 }

func (a *Ints) At(k string) *int {
	if k == R {
		return &a.R
	}
	if k == Theta {
		return &a.Theta
	}
	return &a.Phi
}
