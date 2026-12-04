package Block

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
	Ring "github.com/dtauraso/beadnetwork/Categories/Ring"
	"math"

	"github.com/dtauraso/beadnetwork/Categories/Vectors/polar"
)

type FrameGeometryInputs struct {
	Geom          Geom.NodeGeom
	UpAxis        bool
	CoplanarEdges bool

	TopTiltVectorPhiIdx  int32
	BottomPhiIdx         int32
	NormalPhiIdx         int32
	ReceivedVectorPhiIdx int32
	ReceivedVectorSet    bool
	LatticePoints        int32
	DefaultLatticePoints int32
}

type FrameGeometryOutputs struct {
	Center Vec3

	PolePhi, PoleTheta float64

	RingMatrix [16]float32
	BodyMatrix [16]float32

	LatticePoints int32

	LabelAnchor Vec3

	TopTiltVectorLen float64

	TopTiltVectorIdx int32

	TopTiltVectorPhi    float64
	BottomTiltVectorPhi float64
	CoplanarNormalPhi   float64

	ReceivedVectorLen float64
	ReceivedVectorPhi float64

	TiltArrows []TiltVectors.TiltArrow
}

func DeriveFrameGeometry(in FrameGeometryInputs) FrameGeometryOutputs {
	out := FrameGeometryOutputs{
		Center: Vec3(Geom.NodeWorldPos(in.Geom)),
	}

	out.PolePhi, out.PoleTheta = polar.WorldAxisPole()

	out.RingMatrix, out.BodyMatrix, out.LabelAnchor = NodeShape(out.Center, in.Geom.Kind)

	if in.UpAxis && in.Geom.HasPos {
		out.TopTiltVectorLen = Geom.NodeRadius(in.Geom.Kind)
	}

	points := in.LatticePoints
	if points == 0 {
		points = in.DefaultLatticePoints
	}
	out.LatticePoints = points
	latticePhiStep := 2 * math.Pi / float64(points)

	out.TopTiltVectorIdx = in.TopTiltVectorPhiIdx
	out.TopTiltVectorPhi = float64(in.TopTiltVectorPhiIdx) * latticePhiStep
	out.BottomTiltVectorPhi = float64(in.BottomPhiIdx) * latticePhiStep
	out.CoplanarNormalPhi = float64(in.NormalPhiIdx) * latticePhiStep

	if in.ReceivedVectorSet {
		out.ReceivedVectorLen = Geom.NodeRadius(in.Geom.Kind)
		out.ReceivedVectorPhi = float64(in.ReceivedVectorPhiIdx) * latticePhiStep
	}

	if out.TopTiltVectorLen > 0 {
		out.TiltArrows = append(out.TiltArrows,
			TiltVectors.ArrowMatrices(TiltVectors.Vec3(out.Center), out.TopTiltVectorLen, out.TopTiltVectorPhi, false),
			TiltVectors.ArrowMatrices(TiltVectors.Vec3(out.Center), out.TopTiltVectorLen, out.BottomTiltVectorPhi, false),
			TiltVectors.ArrowMatrices(TiltVectors.Vec3(out.Center), out.TopTiltVectorLen, out.CoplanarNormalPhi, false),
		)
	}
	if out.ReceivedVectorLen > 0 {
		out.TiltArrows = append(out.TiltArrows,
			TiltVectors.ArrowMatrices(TiltVectors.Vec3(out.Center), out.ReceivedVectorLen, out.ReceivedVectorPhi, true),
		)
	}

	return out
}

func NodeShape(center Vec3, kind string) (ring, body [16]float32, label Vec3) {
	ringAxisPhi, ringAxisTheta := Ring.TorusDefaultAxisAngles()
	nodeR := Geom.NodeRadius(kind)
	ring = Ring.RingInstanceMatrixColumnMajor(Ring.Vec3(center), nodeR, ringAxisPhi, ringAxisTheta)
	body = bodyInstanceMatrixColumnMajor(center, nodeR)
	return ring, body, center.Add(Vec3{Y: nodeR})
}

func bodyInstanceMatrixColumnMajor(center Vec3, radius float64) [16]float32 {
	r := float32(radius)
	return [16]float32{
		r, 0, 0, 0,
		0, r, 0, 0,
		0, 0, r, 0,
		float32(center.X), float32(center.Y), float32(center.Z), 1,
	}
}
