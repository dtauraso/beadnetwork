package Store

import (
	"fmt"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

type Col struct {
	Step       int
	Ref        Links.Ref
	At         Links.Place
	Pos, Label Link.Vec3
	In         []Links.InCell
	Out        []Links.OutCell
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
	c := Col{Ref: n.Ref, At: n.At, Pos: n.Pos, Label: n.Label, Out: n.Out}
	if n.In != nil {
		c.In = []Links.InCell{*n.In}
	}
	return c
}

func (c Col) node(id string) Links.Node {
	n := Links.Node{ID: id, Ref: c.Ref, At: c.At, Pos: c.Pos, Label: c.Label, Out: c.Out}
	switch len(c.In) {
	case 0:
	case 1:
		n.In = &c.In[0]
	default:
		panic(fmt.Sprintf("Store.Col.node: node %s has %d links in (from %s and %s) — a node holds one link in, so this file was written before that and needs migrating to one", id, len(c.In), c.In[0].Link.From, c.In[1].Link.From))
	}
	return n
}
