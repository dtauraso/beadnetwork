package StepStore

import "github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"

type Lock struct{ Phi, Theta, R int }

func (k *Lock) At(name string) *int {
	if name == Axis.R {
		return &k.R
	}
	if name == Axis.Theta {
		return &k.Theta
	}
	return &k.Phi
}
