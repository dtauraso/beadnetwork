package PhiTheta

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/AngleArcs"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polar"
)

func (n *PhiTheta) postVectors() {
	var out []polar.Polar
	for _, v := range n.peer.OutVecs() {
		out = append(out, polar.Cart2polar(v))
	}
	n.geom.KindPosts().PostStartVectors(out)
	refPhi, refTheta := n.peer.RefVecs()
	n.geom.KindPosts().PostRefVectors([]Links.Vec3{refPhi, refTheta})
	n.postArcs()
}

func (n *PhiTheta) postArcs() {
	var arcs []AngleArcs.Angle
	if l, ok := n.peer.In(); ok && l.Dir().R*n.peer.Frame.Rho >= 1e-9 {
		phi, theta := n.peer.Frame.Arcs(l, n.peer.InRef())
		arcs = append(arcs, AngleArcs.Angle{At: n.peer.Offset(), Phi: AngleArcs.Path(phi), Theta: AngleArcs.Path(theta)})
	}
	n.geom.KindPosts().PostArcs(arcs)
}

func (n *PhiTheta) postTicks() {
	n.geom.KindPosts().PostTicks(int32(Links.TurnTicks * n.peer.S))
}
