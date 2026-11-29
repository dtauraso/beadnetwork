package Block

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polar"
)

func HeadPoint(center Vec3, vec polar.Polar) Vec3 {
	return center.Add(Vec3(polar.Polar2cart(vec)))
}

func startArrows(g Geom.NodeGeom, center Vec3, starts []polar.Polar) []TiltVectors.TiltArrow {
	size := Geom.NodeRadius(g.Kind)
	var out []TiltVectors.TiltArrow
	for _, vec := range starts {
		head := HeadPoint(center, vec)
		if a, ok := TiltVectors.ArrowBetween(TiltVectors.Vec3(center), TiltVectors.Vec3(head), size, TiltVectors.ArrowStart); ok {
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
