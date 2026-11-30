package Links

import (
	"fmt"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polarindex"
)

type Place = polarindex.Place

type Ref struct{ Phi, Theta, S int }

func RefTurn(ref Ref) Link.Turn {
	return Link.Turn{Phi: float64(ref.Phi) / Link.TurnTicks, Theta: float64(ref.Theta) / Link.TurnTicks}
}

func MustBeRefCount(id string, ref Ref) {
	const most = 1 << 40
	for _, v := range []int{ref.Phi, ref.Theta, ref.S} {
		if v > most || v < -most {
			panic(fmt.Sprintf("Links.MustBeRefCount: node %s holds %d in a ref file, which is a float64 read as an int64 — the reference Δφ, Δθ and s are whole numbers stored as int64, so this file was written before they were", id, v))
		}
	}
}
