package Pairs

import (
	"math"

	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
	"github.com/dtauraso/beadnetwork/Categories/Scene/Camera"
)

var tickValueNames = []string{"tickX0", "tickY0", "tickZ0", "tickX1", "tickY1", "tickZ1", "tickTheta"}

func writeTicks(w *BlobWriter, center Link.Vec3, kind string, count int32) {
	reach := Geom.NodeRadius(kind) * (1 - Geom.ShadingParamNodeRingTubeRatio)
	tick := func(dir Link.Vec3, theta uint8) {
		to := center.Add(dir.Scale(reach))
		w.F32("tickX0", float32(center.X))
		w.F32("tickY0", float32(center.Y))
		w.F32("tickZ0", float32(center.Z))
		w.F32("tickX1", float32(to.X))
		w.F32("tickY1", float32(to.Y))
		w.F32("tickZ1", float32(to.Z))
		w.U8("tickTheta", theta)
	}
	for i := range count {
		phi := 2 * math.Pi * float64(i) / float64(count)
		tick(Camera.AnglesToWorldOffset(1, phi, TiltVectors.ArrowRingDiskTheta).Normalize(), 0)
	}
	for i := range count {
		theta := 2 * math.Pi * float64(i) / float64(count)
		tick(Link.Vec3{X: math.Cos(theta), Z: math.Sin(theta)}, 1)
	}
}
