package Dispatch

import (
	"context"
	"sync"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Panel"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/SliderPanel"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/AngleDropdown"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder"
	clock "github.com/dtauraso/beadnetwork/Categories/Clock"
	"github.com/dtauraso/beadnetwork/Categories/Node"
	edge "github.com/dtauraso/beadnetwork/Categories/Node/Edge"
	"github.com/dtauraso/beadnetwork/Categories/Node/Geom"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
	SceneB "github.com/dtauraso/beadnetwork/Categories/Scene"
	"github.com/dtauraso/beadnetwork/Categories/Scene/Scenes"
	"github.com/dtauraso/beadnetwork/Categories/Scene/View"
	Flags "github.com/dtauraso/beadnetwork/Categories/Scene/View/Flags"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polarindex"
)

type MoveDispatch struct {
	MR Movers

	GS SceneB.GeomSeeds

	Sw StreamWiring

	UI View.UIState

	Mover Node.NodeMover

	Scenes Scenes.SceneSwitch

	RT RowTables

	Inboxes TiltVectors.TiltEditInboxes

	Links *Links.Mesh
}

func (md *MoveDispatch) Start(ctx context.Context) *sync.WaitGroup {
	return md.MR.Start(ctx)
}

func initMoveDispatchUIDefaults(md *MoveDispatch) {
	md.UI.OV = Flags.DefaultOverlayState()
	md.UI.PN = Panel.DefaultPanelState()
	md.UI.Speed = 1
	md.UI.ClockDivisor = 1
	md.UI.LatticePoints = AngleDropdown.DefaultLatticePoints
}

func (md *MoveDispatch) bindUIClosures() {
	md.UI.NodeRowFor = md.RT.NodeRowFor
}

func NewMoveDispatch(geoms map[string]Geom.NodeGeom, edgeEndpoints map[string]edge.EdgeEndpoints, nodeOrder, edgeOrder []string, clk clock.Clock, speedSinks *SliderPanel.Sinks, rowCount int, constants polarindex.SceneConstants) (*MoveDispatch, error) {
	nodeOrder, edgeOrder = resolveSeedOrders(geoms, edgeEndpoints, nodeOrder, edgeOrder)

	md := &MoveDispatch{}
	md.MR = NewMovers()
	initMoveDispatchUIDefaults(md)

	if err := md.buildGeomSeeds(geoms, edgeEndpoints, nodeOrder, edgeOrder); err != nil {
		return nil, err
	}
	md.buildNodeMovers(geoms, clk, constants)
	md.wireMutualPairs(edgeEndpoints)
	md.buildEdgeTable(edgeEndpoints)
	md.wireNodeEdgeIDs()
	md.buildRowTables(rowCount)
	md.bindUIClosures()

	return md, nil
}

func (md *MoveDispatch) sendLink(ctx context.Context, to string, msg any) {
	if md.Links == nil {
		return
	}
	md.Links.Send(ctx, "", Links.Envelope{To: to, Msg: msg})
}

func (md *MoveDispatch) persistStep() {
	if dir := md.UI.Builder.Root; dir != "" {
		if err := md.UI.Builder.WriteSteps(); err != nil {
			View.LogPersistErr("sheet_step_persist", dir, err)
		}
	}
}

func (md *MoveDispatch) Refresh() {
	m := &md.UI.Builder
	if err := m.SaveOpen(); err != nil {
		View.LogPersistErr("sync_open", m.Scene, err)
	}
	m.ReadTree()
}

func (md *MoveDispatch) ShowStep(ctx context.Context, was Builder.Shown) {
	md.Refresh()
	md.send(ctx, md.UI.Builder.Changes(was))
}

func (md *MoveDispatch) change(ctx context.Context, do func()) {
	was := md.UI.Builder.Shown()
	do()
	md.send(ctx, md.UI.Builder.Changes(was))
}

func (md *MoveDispatch) send(ctx context.Context, es []Links.Envelope) {
	if len(es) == 0 {
		return
	}
	for _, e := range es {
		md.sendLink(ctx, e.To, e.Msg)
	}
	md.Settle(ctx)
}

func (md *MoveDispatch) runStepHead(ctx context.Context, a Sheet.Act, sign int, typed *float64) {
	m := &md.UI.Builder
	if typed != nil && a.Op == Builder.OpAllScale {
		m.StepHead(a.I).Scale = max(1, int(*typed))
		md.persistStep()
		return
	}
	if md.runPlay(ctx, a) {
		return
	}
	was := m.Shown()
	refused, err := m.StepHeadEdit(a, sign)
	if err != nil {
		View.LogPersistErr("sheet_step_amount", m.Root, err)
	}
	md.persistStep()
	if refused != "" {
		m.Refused = refused
	}
	md.ShowStep(ctx, was)
}

func (md *MoveDispatch) ReadNode(id string) Links.Node {
	s, _ := md.Links.Read(id)
	if s.Refused != "" {
		md.UI.Builder.Refused = s.Refused
	}
	return s.Node
}

func DrainLinkReports(md *MoveDispatch) {
	if md == nil || md.Links == nil {
		return
	}
	m := &md.UI.Builder
	before := m.Now
	m.Now = clock.HumanTick(m.TickMs)
	played := md.playTick(context.TODO())
	if m.On() || m.Now != before || played {
		md.UI.EmitViewFrame(nil)
	}
}

func (md *MoveDispatch) runFolderPlay(ctx context.Context) {
	m := &md.UI.Builder
	if !md.stopPlay(ctx) {
		md.change(ctx, func() { m.StartFolder(clock.HumanTick(m.TickMs)) })
	}
}

func (md *MoveDispatch) runPlay(ctx context.Context, a Sheet.Act) bool {
	if a.Op != Builder.OpAllPlay {
		return false
	}
	m := &md.UI.Builder
	if !md.stopPlay(ctx) {
		md.change(ctx, func() { m.StartPlay(a.I, clock.HumanTick(m.TickMs)) })
	}
	return true
}

func (md *MoveDispatch) playTick(ctx context.Context) bool {
	m := &md.UI.Builder
	ticked := false
	md.change(ctx, func() { ticked = m.NextFolderStep(m.Now) || m.PlayTick(m.Now) })
	return ticked
}

func (md *MoveDispatch) stopPlay(ctx context.Context) bool {
	was := false
	md.change(ctx, func() { was = md.UI.Builder.StopPlay() })
	return was
}
