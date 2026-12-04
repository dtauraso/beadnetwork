package Topology

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

func LinkFrame(spec TopoSpec) Link.Frame {
	rho := spec.Rho
	if rho <= 0 && len(spec.Nodes) > 0 {
		rho = Geom.NodeRadius(spec.Nodes[0].Type)
	}
	c := spec.Constants
	return Link.Frame{Rho: rho, Cr: c.ConstantR, Tphi: c.MaxIndexPhi, Ttheta: c.MaxIndexTheta}
}

func (spec *TopoSpec) addIn(id string, links []Link.Link, selected string) {
	spec.Links = append(spec.Links, links...)
	if selected == "" {
		return
	}
	if spec.Selected == nil {
		spec.Selected = map[string]string{}
	}
	spec.Selected[id] = selected
}

func LinkSeed(spec TopoSpec, sceneS, tickMs int) Links.Seed {
	sd := Links.Seed{Frame: LinkFrame(spec), Places: map[string]Links.Place{}, S: sceneS, Refs: map[string]Links.Ref{}, Links: spec.Links, Selected: spec.Selected, TickMs: tickMs}
	for _, n := range spec.Nodes {
		sd.Refs[n.ID] = Links.Ref{Phi: n.RefPhi, Theta: n.RefTheta, S: n.RefS}
		Links.MustBeRefCount(n.ID, sd.Refs[n.ID])
		if n.At != nil {
			sd.Places[n.ID] = *n.At
		}
	}
	return sd
}
