package Links

import (
	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

const All = "*"

type Envelope struct {
	To  string
	Msg any
}

type StepAll struct {
	Round int
	H     int64
}

const KBoth = "both"

type Amount struct {
	Pair string
	D    Axis.Ints
}

type Select struct {
	Name string
}

type SetS struct{ V int }

type SetTickMs struct{ V int }

type Connect struct {
	From string
	At   Place
}

type Disconnect struct {
	From string
}

type Linked struct {
	From string
}

type Unlinked struct {
	From string
}

type Put struct {
	From  string
	At    Link.Vec3
	Round int
}

type Moved struct {
	ID    string
	By    Link.Vec3
	At    Link.Vec3
	Round int
}
