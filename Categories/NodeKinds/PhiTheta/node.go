package PhiTheta

import (
	"context"
	"fmt"

	clock "github.com/dtauraso/beadnetwork/Categories/Clock"
	NodeCat "github.com/dtauraso/beadnetwork/Categories/Node"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/Pairs"
)

type PhiTheta struct {
	geom *NodeCat.NodeGeometry

	In      Links.Inbox
	toPairs chan<- Pairs.Change
	mesh    *Links.Mesh
	peer   *Links.Peer
	tickMs int
	showAt  int64
	refused string
	ctx     context.Context
}

func (n *PhiTheta) send(out []Links.Envelope) {
	for _, e := range out {
		n.mesh.Send(n.ctx, n.peer.ID, e)
	}
}

func (n *PhiTheta) breadcrumb(label, value string) {
	n.geom.Trace().Post([]NodeCat.RowEvent{{
		Kind: NodeCat.KindBreadcrumb, Label: label, Debug: 1,
		NodeRow: n.geom.Stream().NodeRow(),
		PortRow: -1, TargetRow: -1, TargetPortRow: -1, EdgeRow: -1, Slot: -1,
		Text: value,
	}})
}

func (n *PhiTheta) Update(ctx context.Context) {
	n.ctx = ctx
	n.peer.SetGeom(n.nodeGeom())
	n.postTicks()
	n.publish()
	out := n.mesh.StateOut(n.peer.ID)
	n.mesh.Started(n.peer.ID)
	defer n.mesh.Gone(n.peer.ID)

	h := clock.HumanTick(n.tickMs)
	pending := false
	for {
		t := clock.NextHumanTickTimer(n.tickMs)
		select {
		case <-ctx.Done():
			t.Stop()
			return
		case out <- Links.State{Node: n.peer.Node(), Refused: n.refused}:
			t.Stop()
			n.refused = ""
		case msg := <-n.In.In:
			t.Stop()
			pending = n.take(ctx, msg) || pending
		case <-t.C:
		}
		if now := clock.HumanTick(n.tickMs); now != h {
			h = now
			if pending && n.peer.Ready() && h >= n.showAt {
				n.apply()
				pending = false
			}
			n.mesh.PostTiming(Links.Timing{ID: n.peer.ID, H: h})
		}
	}
}

func (n *PhiTheta) take(ctx context.Context, msg any) bool {
	if t, ok := msg.(Links.SetTickMs); ok {
		n.tickMs = max(t.V, 1)
		n.geom.RunOnHumanTicks(n.tickMs)
		return false
	}
	if s, ok := msg.(Links.StepAll); ok {
		n.showAt = s.H + 2
	}
	out := n.peer.Handle(msg)
	n.send(out)
	in := ""
	if l, ok := n.peer.In(); ok {
		in = l.Name()
	}
	n.breadcrumb("msg", fmt.Sprintf("%T %+v | at=%+v in=[%s] sent=%d", msg, msg, *n.peer.At, in, len(out)))
	return true
}

func (n *PhiTheta) apply() {
	c := n.peer.TakeChanges()
	n.tellPairs(c)
	if c.Place {
		n.geom.KindPosts().PostPlace(*n.peer.At)
	}
	if c.S {
		n.postTicks()
	}
	n.publishWith(c.Refused)
}

func (n *PhiTheta) tellPairs(c Links.Changes) {
	if !c.Ref && !c.Link && !c.Place {
		return
	}
	m := Pairs.Change{ID: n.peer.ID, Moved: c.Place, At: *n.peer.At}
	if c.Ref {
		ref := *n.peer.Ref
		m.Ref = &ref
	}
	if l, ok := n.peer.In(); ok && c.Link {
		m.In = &l
	}
	select {
	case n.toPairs <- m:
	case <-n.ctx.Done():
	}
}

func (n *PhiTheta) postTicks() {
	n.geom.KindPosts().PostTicks(int32(Link.TurnTicks * n.peer.S))
}

func (n *PhiTheta) publish() { n.publishWith("") }

func (n *PhiTheta) publishWith(refused string) {
	n.peer.Snap()
	n.writeNode()
	if refused != "" {
		n.refused = refused
	}
}

func (a BuildArgs) Geom() *NodeCat.NodeGeometry {
	if a.Deps == nil {
		return nil
	}
	ng, _ := a.Deps.SelfDriveGeom(a.Name).(*NodeCat.NodeGeometry)
	return ng
}

var Builder = BuilderFor("PhiTheta",
	func(a BuildArgs) (any, error) {
		n := &PhiTheta{}
		n.geom = a.Geom()
		n.In, n.mesh = a.Inbox(), a.Mesh()
		n.toPairs = a.PairsInbox()
		seed := a.Seed()
		if _, ok := seed.Places[a.Name]; !ok {
			return nil, fmt.Errorf("PhiTheta: node %q has no float place (base/at-r.bin, at-phi.bin, at-theta.bin) — a links node is placed on the scene sphere by its own place, and has nowhere to stand without one", a.Name)
		}
		n.peer = Links.NewPeer(a.Name, seed)
		n.tickMs = max(seed.TickMs, 1)
		n.geom.HumanTicksOnly(n.tickMs)
		n.breadcrumb("built", fmt.Sprintf("node=%s s=%d at=%+v in=%+v", a.Name, n.peer.S, *n.peer.At, seed.Links))
		return n, nil
	})
