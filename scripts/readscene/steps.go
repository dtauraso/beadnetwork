package main

import (
	"encoding/json"
	"fmt"
	"maps"
	"os"

	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/Pairs"
	"github.com/dtauraso/beadnetwork/Categories/Scene/Topology"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polarindex"
)

type jsonButton struct {
	K    string `json:"k"`
	Sign int    `json:"sign"`
}

type jsonRun struct {
	Sequence int          `json:"sequence"`
	Presses  []jsonButton `json:"presses"`
	Refused  []string     `json:"refused"`
	Before   jsonSequence `json:"before"`
	After    jsonSequence `json:"after"`
}

var (
	phiUp   = jsonButton{Axis.Phi, 1}
	thetaUp = jsonButton{Axis.Theta, 1}
	rUp     = jsonButton{Axis.R, 1}
)

var singles = []jsonButton{
	{Axis.Phi, 1}, {Axis.Phi, -1}, {Axis.Theta, 1}, {Axis.Theta, -1},
	{Axis.R, 1}, {Axis.R, -1}, {Links.KBoth, 1}, {Links.KBoth, -1},
}

var orders = [][]jsonButton{
	{phiUp, thetaUp, rUp}, {phiUp, rUp, thetaUp}, {thetaUp, phiUp, rUp},
	{thetaUp, rUp, phiUp}, {rUp, phiUp, thetaUp}, {rUp, thetaUp, phiUp},
}

func pressed(b jsonButton) Axis.Ints {
	var d Axis.Ints
	if b.K == Links.KBoth {
		d.Phi, d.Theta = b.Sign, b.Sign
		return d
	}
	*d.At(b.K) = b.Sign
	return d
}

func run(seed Links.Seed, ids []string, presses []jsonButton) (Links.Seed, []string) {
	peers := map[string]*Links.Peer{}
	for _, id := range ids {
		peers[id] = Links.NewPeer(id, seed)
	}
	places := maps.Clone(seed.Places)
	for _, b := range presses {
		for _, l := range seed.Links {
			p, ok := peers[l.To]
			from, placed := places[l.From]
			if !ok || !placed {
				continue
			}
			p.Handle(Links.Amount{Pair: l.Name(), D: pressed(b)})
			for _, m := range p.Ins() {
				if m.Name() == l.Name() {
					places[l.To] = Pairs.Place(seed.Frame, from, seed.Refs[l.From], m, places[l.To])
				}
			}
		}
	}
	return collect(seed, ids, peers, places)
}

func collect(seed Links.Seed, ids []string, peers map[string]*Links.Peer, places map[string]Links.Place) (Links.Seed, []string) {
	after := Links.Seed{Frame: seed.Frame, Places: places, S: seed.S}
	refused := []string{}
	for _, id := range ids {
		p := peers[id]
		if c := p.TakeChanges(); c.Refused != "" {
			refused = append(refused, c.Refused)
		}
		after.S = p.S
	}
	for _, l := range seed.Links {
		if p, ok := peers[l.To]; ok {
			for _, m := range p.Ins() {
				if m.From == l.From {
					l = m
				}
			}
		}
		after.Links = append(after.Links, l)
	}
	return after, refused
}

func dumpRuns(root string, seqs []int, constants polarindex.SceneConstants, lists [][]jsonButton) int {
	status := 0
	all := []jsonRun{}
	for _, k := range seqs {
		spec, err := loadSequence(root, k, constants)
		if err != nil {
			fmt.Fprintf(os.Stderr, "readscene: step %d: %v\n", k, err)
			status = 1
			continue
		}
		seed := Topology.LinkSeed(spec, sequenceS(root, k), 0)
		var ids []string
		for _, n := range spec.Nodes {
			ids = append(ids, n.ID)
		}
		before := sequenceJSON(root, k, spec, seed)
		for _, presses := range lists {
			after, refused := run(seed, ids, presses)
			all = append(all, jsonRun{Sequence: k, Presses: presses, Refused: refused, Before: before, After: sequenceJSON(root, k, spec, after)})
		}
	}
	if err := json.NewEncoder(os.Stdout).Encode(all); err != nil {
		fmt.Fprintf(os.Stderr, "readscene: %v\n", err)
		return 1
	}
	return status
}

func singlePresses() [][]jsonButton {
	var out [][]jsonButton
	for _, b := range singles {
		out = append(out, []jsonButton{b})
	}
	return out
}
