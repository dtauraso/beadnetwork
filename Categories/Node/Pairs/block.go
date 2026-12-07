package Pairs

import (
	"fmt"
	"maps"
	"path/filepath"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Block"
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
)

const nodeKind = "PhiTheta"

var anchorNames = []string{"poleAnchorX", "poleAnchorY", "poleAnchorZ", "labelAnchorX", "labelAnchorY", "labelAnchorZ"}

var PairsValueNames = buildValueNames()

func buildValueNames() []string {
	names := slices.Clone(TiltVectors.TiltValueNames)
	names = append(names, "row")
	names = append(names, anchorNames...)
	for _, prefix := range []string{"ring", "body"} {
		for m := range 16 {
			names = append(names, fmt.Sprintf("%sM%d", prefix, m))
		}
	}
	return append(names, tickValueNames...)
}

func BlockRelPath() string { return "view/pairs/block.bin" }

func newBlockWriter(sceneRoot string) *BlobWriter {
	if sceneRoot == "" {
		return nil
	}
	return NewBlobWriter(filepath.Join(sceneRoot, filepath.FromSlash(BlockRelPath())), PairsValueNames)
}

func (p *Pairs) center(id string) (Link.Vec3, bool) {
	at, ok := p.places[id]
	if !ok {
		return Link.Vec3{}, false
	}
	return p.sceneCenter.Add(p.frame.At(at)), true
}

func (p *Pairs) centers() map[string]Link.Vec3 {
	out := make(map[string]Link.Vec3, len(p.places))
	for id := range p.places {
		out[id], _ = p.center(id)
	}
	return out
}

func (p *Pairs) arrows() []TiltVectors.TiltArrow {
	size := Geom.NodeRadius(nodeKind)
	var out []TiltVectors.TiltArrow
	for _, l := range p.pairs {
		b, ok := p.center(l.To)
		if !ok {
			continue
		}
		tail := b.Sub(p.Vec(l))
		if a, ok := TiltVectors.ArrowBetween(tail, b, size, TiltVectors.ArrowStart); ok {
			out = append(out, a)
		}
	}
	for _, id := range slices.Sorted(maps.Keys(p.refs)) {
		c, ok := p.center(id)
		if !ok {
			continue
		}
		ref := p.refs[id]
		phi, theta := p.frame.RefVecs(ref.S, Links.RefTurn(ref))
		for _, v := range []Link.Vec3{phi, theta} {
			if a, ok := TiltVectors.ArrowBetween(c, c.Add(v), size, TiltVectors.ArrowRef); ok {
				out = append(out, a)
			}
		}
	}
	return out
}

func (p *Pairs) writeNodes(w *BlobWriter) {
	for _, id := range slices.Sorted(maps.Keys(p.places)) {
		row, ok := p.rows[id]
		if !ok {
			continue
		}
		c, _ := p.center(id)
		ring, body, label := Block.NodeShape(c, nodeKind)
		w.I32("row", row)
		for i, v := range []float64{c.X, c.Y, c.Z, label.X, label.Y, label.Z} {
			w.F32(anchorNames[i], float32(v))
		}
		for m := range 16 {
			w.F32(fmt.Sprintf("ringM%d", m), ring[m])
			w.F32(fmt.Sprintf("bodyM%d", m), body[m])
		}
		writeTicks(w, c, nodeKind, int32(Link.TurnTicks*p.refs[id].S))
	}
}

func (p *Pairs) publish() {
	select {
	case <-p.centersOut:
	default:
	}
	p.centersOut <- p.centers()
	if p.out == nil {
		return
	}
	p.out.Begin()
	TiltVectors.WriteTiltArrowValues(p.out, p.arrows())
	p.writeNodes(p.out)
	if err := p.out.Flush(); err != nil {
		p.trace.breadcrumb("pairs-block-write", fmt.Sprintf("%v", err), Link.Vec3{})
	}
}
