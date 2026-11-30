package Block

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polar"
)

func inArrows(g Geom.NodeGeom, center Vec3, ins []polar.Polar) []TiltVectors.TiltArrow {
	size := Geom.NodeRadius(g.Kind)
	var out []TiltVectors.TiltArrow
	for _, vec := range ins {
		tail := center.Sub(Vec3(polar.Polar2cart(vec)))
		if a, ok := TiltVectors.ArrowBetween(tail, center, size, TiltVectors.ArrowStart); ok {
			out = append(out, a)
		}
	}
	return out
}

func refArrows(g Geom.NodeGeom, center Vec3, refs []Vec3) []TiltVectors.TiltArrow {
	size := Geom.NodeRadius(g.Kind)
	var out []TiltVectors.TiltArrow
	for _, v := range refs {
		if a, ok := TiltVectors.ArrowBetween(center, center.Add(v), size, TiltVectors.ArrowRef); ok {
			out = append(out, a)
		}
	}
	return out
}
