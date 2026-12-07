package Builder

import (
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Board"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Pills/Builder/StepStore"
)

func (m Model) leavesUnder(p []int) [][]int {
	var out [][]int
	for _, l := range m.Leaves {
		if under(l, p) {
			out = append(out, l)
		}
	}
	return out
}

func (m *Model) runFolder(paths [][]int, now int64) {
	if len(paths) == 0 {
		return
	}
	m.Folder = &FolderRun{Paths: paths}
	m.startRun(paths[0], now)
}

const OpFolderPlay = "folder-play"

type FolderRun struct {
	Paths [][]int
	I     int
}

func (m Model) folderPlayChip() *Board.Chip {
	c := Board.Chip{Label: "▶", Act: Act{Op: OpFolderPlay}}
	if f := m.Folder; f != nil {
		c.Label, c.Lit = "■ step "+itoa(f.I+1)+"/"+itoa(len(f.Paths)), true
	}
	return &c
}

func (m *Model) StartFolder(now int64) {
	m.runFolder(m.leavesUnder(StepStore.LevelPath(m.Level)), now)
}

func (m *Model) NextFolderStep(now int64) bool {
	f := m.Folder
	if f == nil || m.Play != nil {
		return false
	}
	if f.I++; f.I >= len(f.Paths) {
		m.Folder = nil
		return false
	}
	m.startRun(f.Paths[f.I], now)
	return true
}

func (m *Model) StopPlay() bool {
	was := m.Folder != nil || m.Play != nil
	m.Folder, m.Play = nil, nil
	return was
}

func (m *Model) PlayTick(now int64) bool {
	p := m.Play
	if p == nil || now < p.At {
		return false
	}
	p.At = now + 1
	p.K++
	if p.K >= p.N {
		m.Play = nil
	}
	return true
}
