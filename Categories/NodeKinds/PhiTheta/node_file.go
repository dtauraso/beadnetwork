package PhiTheta

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Files"
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links/Store"
)

func (n *PhiTheta) nodeGeom() Links.NodeGeom {
	return Links.NodeGeom{NodeR: Geom.NodeRadius(n.geom.Kind())}
}

func (n *PhiTheta) setShown(f Links.Seed) {
	n.shown = Links.ShownAt(f.Frame, f.Places[n.peer.ID], n.nodeGeom())
}

func (n *PhiTheta) writeNode() {
	root := n.geom.PersistRoot()
	if root == "" {
		return
	}
	nd := n.peer.Node()
	if err := Store.WriteNode(Store.NodePath(Files.NodeDir(root, nd.ID)), nd); err != nil {
		n.breadcrumb("node-persist", err.Error())
	}
}
