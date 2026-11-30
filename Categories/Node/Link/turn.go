package Link

import (
	"math"
)

type Turn struct{ Phi, Theta float64 }

func (r Turn) In(s int) Angles {
	t := float64(TurnTicks * s)
	return Angles{Phi: r.Phi * t, Theta: r.Theta * t}
}

func (r Turn) Rotate(v Vec3) Vec3 {
	sb, cb := math.Sincos(2 * math.Pi * r.Theta)
	sa, ca := math.Sincos(2 * math.Pi * r.Phi)
	x, z := v.X*cb-v.Z*sb, v.X*sb+v.Z*cb
	return Vec3{X: x*ca + v.Y*sa, Y: v.Y*ca - x*sa, Z: z}
}

func (r Turn) Unrotate(v Vec3) Vec3 {
	sb, cb := math.Sincos(2 * math.Pi * r.Theta)
	sa, ca := math.Sincos(2 * math.Pi * r.Phi)
	x, y := v.X*ca-v.Y*sa, v.X*sa+v.Y*ca
	return Vec3{X: x*cb + v.Z*sb, Y: y, Z: v.Z*cb - x*sb}
}

func (f Frame) LinkVec(l Link, ref Turn) Vec3 {
	p, d := l.Delta.Drawn()
	return ref.Rotate(f.Vec(p, d))
}

func (f Frame) RefVecs(s int, r Turn) (phi, theta Vec3) {
	return r.Rotate(f.cart(s, 1, 0, 0)), r.Rotate(f.cart(s, 1, half(s)/2, 0))
}
