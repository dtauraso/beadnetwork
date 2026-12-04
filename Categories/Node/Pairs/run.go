package Pairs

import (
	"context"
	"maps"
	"os"
	"path/filepath"
	"slices"
	"time"

	NodeCat "github.com/dtauraso/beadnetwork/Categories/Node"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

func TraceRelPath() string { return "view/pairs/trace.bin" }

type trace struct{ path string }

func newTrace(sceneRoot string) trace {
	if sceneRoot == "" {
		return trace{}
	}
	return trace{path: filepath.Join(sceneRoot, filepath.FromSlash(TraceRelPath()))}
}

func (t trace) truncate() {
	if t.path == "" {
		return
	}
	if err := os.MkdirAll(filepath.Dir(t.path), 0o755); err != nil {
		return
	}
	if f, err := os.OpenFile(t.path, os.O_TRUNC|os.O_CREATE|os.O_WRONLY, 0o644); err == nil {
		f.Close()
	}
}

func (t trace) breadcrumb(label, text string, v Link.Vec3) {
	if t.path == "" {
		return
	}
	rec := NodeCat.AppendRecord(nil, NodeCat.RowEvent{
		Kind: NodeCat.KindBreadcrumb, Label: label, Debug: 1,
		NodeRow: -1, PortRow: -1, TargetRow: -1, TargetPortRow: -1, EdgeRow: -1, Slot: -1,
		X: v.X, Y: v.Y, Z: v.Z, Text: text,
	}, time.Now().UnixMilli())
	f, err := os.OpenFile(t.path, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
	if err != nil {
		return
	}
	_, _ = f.Write(rec)
	_ = f.Close()
}

func (p *Pairs) Update(ctx context.Context) {
	p.trace.truncate()
	p.check()
	p.publish()
	p.save()
	close(p.started)
	defer close(p.gone)
	for {
		select {
		case <-ctx.Done():
			return
		case c := <-p.nodesToPairs:
			p.take(c)
			p.publish()
			p.save()
		case e := <-p.uiToPairs:
			p.pass(ctx, e)
		case p.pairsToUI <- slices.Clone(p.pairs):
		case p.placesToUI <- maps.Clone(p.places):
		}
	}
}
