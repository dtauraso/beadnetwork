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
		p := f.Places[id]
		was, ok := seed.Places[id]
		same := "node.bin has no place"
		if ok && was == p {
			same = "same as node.bin"
		} else if ok {
			same = fmt.Sprintf("node.bin has φ=%s θ=%s r=%s", num(was.Phi), num(was.Theta), num(was.R))
		}
		fmt.Fprintf(out, "    place %-3s φ=%s θ=%s r=%s   %s\n", id, num(p.Phi), num(p.Theta), num(p.R), same)
	}
	for _, l := range f.Pairs {
		fmt.Fprintf(out, "    pair %s  Δ φ=%d θ=%d r=%d s=%d\n", l.Name(), l.Delta.Phi, l.Delta.Theta, l.Delta.R, l.Delta.S)
	}
}
