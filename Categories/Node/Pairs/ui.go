package Pairs

import (
	"context"
	"fmt"
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

func (p *Pairs) Connect(ctx context.Context, from, to string) {
	p.fromUI(ctx, Links.Envelope{To: to, Msg: Links.Connect{From: from}})
}

func (p *Pairs) Disconnect(ctx context.Context, from, to string) {
	p.fromUI(ctx, Links.Envelope{To: to, Msg: Links.Disconnect{From: from}})
}

func (p *Pairs) fromUI(ctx context.Context, e Links.Envelope) {
	select {
	case p.uiToPairs <- e:
	case <-ctx.Done():
	}
}

func (p *Pairs) Read() []Link.Link {
	select {
	case <-p.started:
	default:
		return slices.Clone(p.seeded)
	}
	select {
	case got := <-p.pairsToUI:
		return got
	case <-p.gone:
		return nil
	}
}

func (p *Pairs) Places() map[string]Links.Place {
	select {
	case <-p.started:
	default:
		return maps.Clone(p.seededAt)
	}
	select {
	case got := <-p.placesToUI:
		return got
	case <-p.gone:
		return nil
	}
}

func (p *Pairs) pass(ctx context.Context, e Links.Envelope) {
	if c, ok := e.Msg.(Links.Connect); ok {
		if _, known := p.places[c.From]; !known {
			p.trace.breadcrumb("pairs-no-place", fmt.Sprintf("%s→%s: %s has no place, so the pair is not made", c.From, e.To, c.From), Link.Vec3{})
			return
		}
	}
	p.mesh.Send(ctx, "", e)
}
