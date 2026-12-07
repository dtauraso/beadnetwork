package Startup

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet/Scalar"
	"github.com/dtauraso/beadnetwork/Categories/Node/Files"
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Scene/Scenes"
)

func FitTopStepsS(scenePath string) error {
	for _, root := range Scenes.StepRoots(scenePath) {
		if err := fitS(root); err != nil {
			return fmt.Errorf("Startup.FitTopStepsS: %s: %w", root, err)
		}
	}
	return nil
}

func subdirs(dir string) []string {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil
	}
	var out []string
	for _, e := range entries {
		if e.IsDir() { // path-resolution-ok: nodes/ holds one directory per node
			out = append(out, e.Name())
		}
	}
	return out
}

func fitS(root string) error {
	sPath := Scenes.SFilePath(root)
	was := Scalar.Load(sPath, 1, 1)
	want := max(was, dropNodeS(root, subdirs(Files.NodesDir(root))))
	if want == was {
		return nil
	}
	return Scalar.Write(sPath, int32(want))
}

func dropNodeS(root string, ids []string) int {
	top := 1
	for _, id := range ids {
		drag, base := Files.PlaceDirs(Files.NodeDir(root, id))
		for _, path := range []string{filepath.Join(drag, Files.FileS), filepath.Join(base, Files.FileS)} {
			s := 1
			if Files.ReadIfExists(path, &s) {
				top = max(top, Link.ShownS(s))
				_ = os.Remove(path)
			}
		}
	}
	return top
}
