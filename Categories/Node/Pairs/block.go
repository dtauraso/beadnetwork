package Pairs

import (
	"fmt"
	"maps"
	"path/filepath"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
)

const arrowKind = "PhiTheta"

func ArrowsRelPath() string { return "view/pairs/arrows.bin" }

func newArrowsWriter(sceneRoot string) *BlobWriter {
	if sceneRoot == "" {
		return nil
	}
	return NewBlobWriter(filepath.Join(sceneRoot, filepath.FromSlash(ArrowsRelPath())), TiltVectors.TiltValueNames)
}

func (p *Pairs) center(id string) (Link.Vec3, bool) {
	at, ok := p.places[id]
	if !ok {
		return Link.Vec3{}, false
	}
	return p.sceneCenter.Add(p.frame.At(at)), true
}

func (p *Pairs) arrows() []TiltVectors.TiltArrow {
	size := Geom.NodeRadius(arrowKind)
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

func (p *Pairs) writeArrows() {
	if p.arrowsOut == nil {
		return
	}
	p.arrowsOut.Begin()
	TiltVectors.WriteTiltArrowValues(p.arrowsOut, p.arrows())
	if err := p.arrowsOut.Flush(); err != nil {
		p.trace.breadcrumb("pairs-arrows-write", fmt.Sprintf("%v", err), Link.Vec3{})
	}
}
