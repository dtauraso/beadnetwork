package Links

import "github.com/dtauraso/beadnetwork/Categories/Node/Link"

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
	From string
	D    Link.Ints
}

type SetS struct{ V int }

type SetTickMs struct{ V int }

type Connect struct {
	From string
	At   Link.Place
}

type Linked struct {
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
