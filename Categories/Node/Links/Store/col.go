package Store

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

type Col struct {
	Ref        Links.Ref
	At         Links.Place
	Pos, Label Link.Vec3
	In         []Links.InCell
	Selected   string
	Counted    bool
}

func (c Col) InFrom(from string) (Links.InCell, bool) {
	for _, in := range c.In {
		if in.Link.From == from {
			return in, true
		}
	}
	return Links.InCell{}, false
}

func colOf(n Links.Node) Col {
	return Col{Ref: n.Ref, At: n.At, Pos: n.Pos, Label: n.Label, In: slices.Clone(n.In), Selected: n.Selected}
}

func (c Col) node(id string) Links.Node {
	return Links.Node{ID: id, Ref: c.Ref, At: c.At, Pos: c.Pos, Label: c.Label, In: slices.Clone(c.In), Selected: c.Selected}
}
