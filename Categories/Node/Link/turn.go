package Link

import (
	"fmt"
	"math"
)

type Turn struct{ Phi, Theta float64 }

func RefTurn(ref Ref) Turn {
	return Turn{Phi: float64(ref.Phi) / TurnTicks, Theta: float64(ref.Theta) / TurnTicks}
}

func MustBeRefCount(id string, ref Ref) {
	const most = 1 << 40
	for _, v := range []int{ref.Phi, ref.Theta, ref.S} {
		if v > most || v < -most {
			panic(fmt.Sprintf("Link.MustBeRefCount: node %s holds %d in a ref file, which is a float64 read as an int64 — the reference Δφ, Δθ and s are whole numbers stored as int64, so this file was written before they were", id, v))
		}
	}
}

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
