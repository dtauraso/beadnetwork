package Block

import (
	TiltB "github.com/dtauraso/beadnetwork/Categories/Node/TiltVectors"
)

func WriteNodeBlock(w *ValueWriter, f NodeState) error {
	if w == nil {
		return nil
	}
	w.Begin()
	WriteNodeValues(w, f)
	TiltB.WriteTiltArrowValues(w, f.TiltArrows)
	return w.Flush()
}

var NodeBlockValueNames = blockValueNames()

func blockValueNames() []string {
	names := make([]string, 0, len(NodeValueNames)+len(TiltB.TiltValueNames))
	names = append(names, NodeValueNames...)
	names = append(names, TiltB.TiltValueNames...)
	return names
}
