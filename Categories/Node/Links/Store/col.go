package Store

import (
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

type Col struct {
	Ref      Links.Ref
	In       []Links.InCell
	Selected string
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
	return Col{Ref: n.Ref, In: slices.Clone(n.In), Selected: n.Selected}
}

func (c Col) node(id string) Links.Node {
	return Links.Node{ID: id, Ref: c.Ref, In: slices.Clone(c.In), Selected: c.Selected}
}
