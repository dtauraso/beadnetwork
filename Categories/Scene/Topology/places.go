package Topology

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/dtauraso/beadnetwork/Categories/Node/Files"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
	"github.com/dtauraso/beadnetwork/Categories/Node/Pairs"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/polarindex"
)

func readOptPlace(baseDir string) *polarindex.Place {
	var p polarindex.Place
	if !readLeaf(filepath.Join(baseDir, Files.FileAtPhi), &p.Phi) ||
		!readLeaf(filepath.Join(baseDir, Files.FileAtTheta), &p.Theta) ||
		!readLeaf(filepath.Join(baseDir, Files.FileAtR), &p.R) {
		return nil
	}
	return &p
}

func PairsPlaces(stepRoot string) (map[string]Links.Place, error) {
	f, err := Pairs.ReadFile(Pairs.FilePath(stepRoot))
	if os.IsNotExist(err) {
		return nil, nil
	}
	if err != nil {
		return nil, fmt.Errorf("loadTree: %w", err)
	}
	return f.Places, nil
}
