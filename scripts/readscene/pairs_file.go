package main

import (
	"bufio"
	"errors"
	"fmt"
	"io/fs"
	"maps"
	"slices"

	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/Pairs"
)

func dumpPairsFile(out *bufio.Writer, stepDir string, seed Links.Seed) {
	path := Pairs.FilePath(stepDir)
	f, err := Pairs.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		fmt.Fprintf(out, "  pairs.bin  (none)\n")
		return
	}
	if err != nil {
		fmt.Fprintf(out, "  pairs.bin  %v\n", err)
		return
	}
	fmt.Fprintf(out, "  pairs.bin  %d places, %d pairs\n", len(f.Places), len(f.Pairs))
	for _, id := range slices.Sorted(maps.Keys(f.Places)) {
		if _, ok := seed.Places[id]; !ok {
			fmt.Fprintf(out, "    place %-3s has no node in this step\n", id)
		}
	}
	for _, l := range f.Pairs {
		in := slices.Contains(seed.Links, l)
		note := "differs from node.bin"
		if in {
			note = "same as node.bin"
		}
		fmt.Fprintf(out, "    pair %s  Δ φ=%d θ=%d r=%d s=%d   %s\n", l.Name(), l.Delta.Phi, l.Delta.Theta, l.Delta.R, l.Delta.S, note)
	}
}
