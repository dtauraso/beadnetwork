package Links

import (
	"context"
	"fmt"
)

const InboxDepth = 1024

type State struct {
	Node    Node
	Refused string
}

type Inbox struct {
	In   chan any
	Wake chan struct{}
}

type stateOut struct {
	ch            chan State
	started, gone chan struct{}
}

type Mesh struct {
	in      map[string]Inbox
	order   []string
	state   map[string]stateOut
	timings map[string]chan Timing
}

func NewMesh() *Mesh {
	return &Mesh{in: map[string]Inbox{}, state: map[string]stateOut{}, timings: map[string]chan Timing{}}
}

func (m *Mesh) Claim(id string) Inbox {
	if _, dup := m.in[id]; dup {
		panic(fmt.Sprintf("Links.Mesh.Claim: node %s claimed its links inbox twice — each node owns exactly one, made when the scene builds it", id))
	}
	in := Inbox{In: make(chan any, InboxDepth), Wake: make(chan struct{}, 1)}
	m.in[id] = in
	m.order = append(m.order, id)
	m.state[id] = stateOut{ch: make(chan State), started: make(chan struct{}), gone: make(chan struct{})}
	m.timings[id] = make(chan Timing, 1)
	return in
}

func (m *Mesh) IDs() []string { return m.order }

func (m *Mesh) Has(id string) bool {
	_, ok := m.in[id]
	return ok
}

func (m *Mesh) StateOut(id string) chan<- State { return m.state[id].ch }

func (m *Mesh) Started(id string) { close(m.state[id].started) }

func (m *Mesh) Gone(id string) { close(m.state[id].gone) }

func (m *Mesh) Read(id string) (State, bool) {
	s, ok := m.state[id]
	if !ok {
		return State{}, false
	}
	select {
	case <-s.started:
	default:
		return State{}, false
	}
	select {
	case st := <-s.ch:
		return st, true
	case <-s.gone:
		return State{}, false
	}
}

func (m *Mesh) Send(ctx context.Context, from string, e Envelope) {
	if e.To != All {
		m.deliver(ctx, e.To, e.Msg)
		return
	}
	for _, id := range m.order {
		if id != from {
			m.deliver(ctx, id, e.Msg)
		}
	}
}

func (m *Mesh) deliver(ctx context.Context, to string, msg any) {
	in, ok := m.in[to]
	if !ok {
		return
	}
	select {
	case in.In <- msg:
	case <-ctx.Done():
		return
	}
	select {
	case in.Wake <- struct{}{}:
	default:
	}
}
