package Store

import (
	"sort"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
)

func ReadLinks(nodeDir string) ([]Link.Link, error) {
	n, _, err := ReadNode(NodePath(nodeDir))
	return n.Links(), err
}

func SortLinks(ls []Link.Link) {
	sort.SliceStable(ls, func(i, j int) bool {
		if ls[i].From != ls[j].From {
			return ls[i].From < ls[j].From
		}
		return ls[i].To < ls[j].To
	})
}

func RemoveLinksTo(nodeDir, from string) error {
	return removeFromNode(nodeDir, from)
}
