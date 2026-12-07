package Store

import (
	"fmt"
	"math"
	"strings"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const (
	BandNode    = "node"
	BandIn      = "in "
	rowPresent  = "present"
	rowSelected = "selected"
)

type GridRow struct {
	Band, Name string
	Int        bool
	V          []float64
	I          []int64
}

func rowsOf[T any](band string, rs []row[T], at func(c *Col) (T, bool), cols []Col) []GridRow {
	var out []GridRow
	for _, r := range rs {
		gr := newRow(band, r.name, r.isInt, len(cols))
		for i := range cols {
			if t, ok := at(&cols[i]); ok {
				gr.set(i, r.cell(t))
			}
		}
		out = append(out, gr)
	}
	return out
}

func bandRows(band string, cols []Col, cell func(c *Col) (Link.Link, bool)) []GridRow {
	present := newRow(band, rowPresent, true, len(cols))
	for i := range cols {
		_, ok := cell(&cols[i])
		present.I[i] = b2i(ok)
	}
	return append([]GridRow{present}, rowsOf(band, linkRows, cell, cols)...)
}

func colRows(cols []Col) []GridRow {
	rows := rowsOf(BandNode, nodeRows, func(c *Col) (Col, bool) { return *c, true }, cols)
	var ins []string
	seen := map[string]bool{}
	for _, c := range cols {
		for _, in := range c.In {
			if k := BandIn + in.Link.From; !seen[k] {
				seen[k], ins = true, append(ins, in.Link.From)
			}
		}
	}
	for _, from := range ins {
		cell := func(c *Col) (Link.Link, bool) { in, ok := c.InFrom(from); return in.Link, ok }
		rows = append(rows, bandRows(BandIn+from, cols, cell)...)
		sel := newRow(BandIn+from, rowSelected, true, len(cols))
		for i, c := range cols {
			in, ok := c.InFrom(from)
			sel.I[i] = b2i(ok && in.Link.Name() == c.Selected)
		}
		rows = append(rows, sel)
	}
	return rows
}

func colsOf(id string, rows []GridRow, cols []Col) error {
	byBand := map[string]map[string]GridRow{}
	var bands []string
	for _, r := range rows {
		for _, x := range r.V {
			if math.IsNaN(x) {
				return fmt.Errorf("row %s %s holds NaN — every cell is a number the node wrote", r.Band, r.Name)
			}
		}
		if byBand[r.Band] == nil {
			byBand[r.Band] = map[string]GridRow{}
			bands = append(bands, r.Band)
		}
		byBand[r.Band][r.Name] = r
	}
	setRows(byBand[BandNode], nodeRows, func(i int) *Col { return &cols[i] }, len(cols))
	for _, band := range bands {
		vs := byBand[band]
		for i := range cols {
			if at(vs, rowPresent, i).Zero() {
				continue
			}
			var l Link.Link
			for _, r := range linkRows {
				r.put(&l, at(vs, r.name, i))
			}
			c := &cols[i]
			switch {
			case strings.HasPrefix(band, BandIn):
				l.From, l.To = strings.TrimPrefix(band, BandIn), id
				c.In = append(c.In, Links.InCell{Link: l})
				if !at(vs, rowSelected, i).Zero() {
					c.Selected = l.Name()
				}
			}
		}
	}
	for i := range cols {
		sortIn(cols[i].In)
	}
	return nil
}

func at(vs map[string]GridRow, name string, i int) Cell { return vs[name].Cell(i) }

func setRows[T any](vs map[string]GridRow, rs []row[T], t func(i int) *T, n int) {
	for i := range n {
		for _, r := range rs {
			r.put(t(i), at(vs, r.name, i))
		}
	}
}

func sortIn(in []Links.InCell) {
	ls := make([]Link.Link, len(in))
	for i, c := range in {
		ls[i] = c.Link
	}
	SortLinks(ls)
	for i, l := range ls {
		in[i] = Links.InCell{Link: l}
	}
}
