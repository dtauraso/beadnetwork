package PhiTheta

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polar"
)

func (n *PhiTheta) postVectors() {
	var out []polar.Polar
	for _, v := range n.peer.InVecs() {
		out = append(out, polar.Cart2polar(v))
	}
	n.geom.KindPosts().PostInVectors(out)
	refPhi, refTheta := n.peer.RefVecs()
	n.geom.KindPosts().PostRefVectors([]Link.Vec3{refPhi, refTheta})
}

func (n *PhiTheta) postTicks() {
	n.geom.KindPosts().PostTicks(int32(Link.TurnTicks * n.peer.S))
}
