package Fill

import (
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Board"
	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
)

type Act = Sheet.Act

type Lock struct {
	Axis  string
	Value string
	Label string
	On    bool
	Cycle Act
	Press Act
}

type Head struct {
	Play   Lock
	Locks  []Lock
	Picked string
}

type CardRow struct {
	Axis    string
	Start   Board.Stepper
	One     Board.Stepper
	Dial    *Board.Dial
	Ruler   *Board.Ruler
	A, B, C Board.Stepper
	Total   string
	Why     string
}

type Card struct {
	Heads     [3]string
	StartHead string
	OneHead   string
	Rows      []CardRow
	Note      string
	Scroll    Act
	SX        float32
	Fixed     string
	Foot      string
}

type Link struct {
	Label    string
	Picked   bool
	Pick     Act
	PickOpen Act
	Gap      Act
	Open     bool
	Fold     Act
	Dial     Board.Dial
	Sum      string
	Hot      bool
	Card     *Card
}

type Node struct {
	Links []Link
}

type Column struct {
	Label    string
	Short    string
	Sub      string
	Open     bool
	Shown    bool
	Fold     Act
	Show     Act
	Progress string
	Name     Board.Field
	Tools    []Board.Chip
	Drop     Board.Chip
	Menu     Act
	MenuOpen bool
	Head     *Head
	Nodes    []Node
}

type PopField struct {
	Label, What, Was string
	Field            Board.Field
}

type Pop struct {
	Tag      string
	Fields   []PopField
	Apply    Act
	Cancel   Act
	CanApply bool
}

type Empty struct {
	Title, Sub string
	Door       Board.Chip
}

type Data struct {
	Crumbs     []Board.Chip
	CrumbName  Act
	FolderPlay *Board.Chip
	TreeScroll Act
	TreeSY     float32
	TreeSplit  Act
	TreeW      float32
	Tabs       []Board.Chip
	Cols       []Column
	Add        Act
	Status     string
	Toast      string
	At         Act
	Undo       Act
	Dismiss    Act
	Pop        *Pop
	Empty      *Empty
	Net        *Net
	New        *NewNode

	Tree      []TreeRow
	TreeFind  *Board.Field
	TreeEmpty string
}

type Net struct {
	Nodes []NetNode
	IDs   []string
	Cells [][]NetCell
}

type NetNode struct {
	ID         string
	X, Y       float32
	Phi, Theta Board.Stepper
}

type NetField struct {
	Name  string
	Field Board.Field
}

type NetCell struct {
	Self, Linked, Picked bool
	Act                  Act
}

type TreeRow struct {
	Label    string
	Depth    int
	Kids     int
	Add      bool
	Open     bool
	Here     bool
	Shown    bool
	Go       Act
	Fold     Act
	Menu     Act
	Name     Act
	MenuOpen bool
	Items    []Board.Chip
	Drop     Board.Chip
}

type NewNode struct {
	Add     Act
	Centers []Board.Chip
	At      []NetField
	Drops   []Board.Chip
}
