package main

//go:generate go run .

import (
	"os"
	"path/filepath"

	"github.com/dtauraso/beadnetwork/scripts/genpaths"

	"github.com/dtauraso/beadnetwork/Categories/Node/Pairs"
)

func writePathFiles(pathsDir string) error {
	if err := os.MkdirAll(pathsDir, 0o755); err != nil {
		return err
	}
	if err := genpaths.WriteIfChanged(filepath.Join(pathsDir, "block.bin"), []byte(Pairs.ArrowsRelPath()), 0o644); err != nil {
		return err
	}
	entries, err := os.ReadDir(pathsDir)
	if err != nil {
		return err
	}
	for _, e := range entries {
		if e.IsDir() || e.Name() == "block.bin" { // path-resolution-ok: the generator's own output directory
			continue
		}
		if err := os.Remove(filepath.Join(pathsDir, e.Name())); err != nil {
			return err
		}
	}
	return nil
}

func main() {
	genpaths.SetName("Categories/Node/Pairs/layout")
	_, srcRoot := genpaths.Roots()

	pathsDir := filepath.Join(srcRoot, "Node", "Pairs", "paths")
	if err := writePathFiles(pathsDir); err != nil {
		genpaths.Fatalf("write pairs paths: %v", err)
	}
	genpaths.Announce(pathsDir, 1, "pairs arrows path")
}
