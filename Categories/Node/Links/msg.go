package Links

import (
	"github.com/dtauraso/beadnetwork/Categories/Vectors/Axis"
)

const All = "*"

type Envelope struct {
	To  string
	Msg any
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
}

type Disconnect struct {
	From string
}
