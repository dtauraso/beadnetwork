package Pairs

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"io"
	"maps"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"github.com/dtauraso/beadnetwork/Categories/Node/Link"
	"github.com/dtauraso/beadnetwork/Categories/Node/Links"
)

const (
	FilePairs    = "pairs.bin"
	pairsMagic   = "PAIR"
	pairsVersion = 1
)

type File struct {
	Places map[string]Links.Place
	Pairs  []Link.Link
}

func FilePath(stepRoot string) string { return filepath.Join(stepRoot, FilePairs) }

func encodeFile(f File) []byte {
	var b bytes.Buffer
	le := binary.LittleEndian
	b.WriteString(pairsMagic)
	_ = binary.Write(&b, le, uint32(pairsVersion))
	ids := slices.Sorted(maps.Keys(f.Places))
	_ = binary.Write(&b, le, uint32(len(ids)))
	for _, id := range ids {
		at := f.Places[id]
		putStr(&b, id)
		_ = binary.Write(&b, le, [3]float64{at.R, at.Phi, at.Theta})
	}
	pairs := slices.SortedFunc(slices.Values(f.Pairs), func(a, b Link.Link) int { return strings.Compare(a.Name(), b.Name()) })
	_ = binary.Write(&b, le, uint32(len(pairs)))
	for _, l := range pairs {
		putStr(&b, l.From)
		putStr(&b, l.To)
		_ = binary.Write(&b, le, [4]int64{int64(l.Delta.Phi), int64(l.Delta.Theta), int64(l.Delta.R), int64(l.Delta.S)})
	}
	return b.Bytes()
}

func WriteFile(path string, f File) error {
	b := encodeFile(f)
	if was, err := os.ReadFile(path); err == nil && bytes.Equal(was, b) {
		return nil
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, b, 0o644); err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

func ReadFile(path string) (File, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return File{}, err
	}
	if !bytes.HasPrefix(data, []byte(pairsMagic)) {
		return File{}, fmt.Errorf("Pairs.ReadFile: %s does not start with %q, so it is not a pairs file", path, pairsMagic)
	}
	r, le := bytes.NewReader(data[len(pairsMagic):]), binary.LittleEndian
	var ver, n uint32
	_ = binary.Read(r, le, &ver)
	if ver != pairsVersion {
		return File{}, fmt.Errorf("Pairs.ReadFile: %s is version %d, and this build reads version %d", path, ver, pairsVersion)
	}
	f := File{Places: map[string]Links.Place{}}
	if err := binary.Read(r, le, &n); err != nil {
		return f, fmt.Errorf("Pairs.ReadFile: %s ends inside its header: %w", path, err)
	}
	for i := range n {
		id, err := getStr(r)
		var v [3]float64
		if err == nil {
			err = binary.Read(r, le, &v)
		}
		if err != nil {
			return f, fmt.Errorf("Pairs.ReadFile: %s ends inside place %d: %w", path, i, err)
		}
		f.Places[id] = Links.Place{R: v[0], Phi: v[1], Theta: v[2]}
	}
	if err := binary.Read(r, le, &n); err != nil {
		return f, fmt.Errorf("Pairs.ReadFile: %s ends before its pair count: %w", path, err)
	}
	for i := range n {
		from, err := getStr(r)
		to, err2 := getStr(r)
		var d [4]int64
		if err == nil && err2 == nil {
			err = binary.Read(r, le, &d)
		}
		if err == nil {
			err = err2
		}
		if err != nil {
			return f, fmt.Errorf("Pairs.ReadFile: %s ends inside pair %d: %w", path, i, err)
		}
		f.Pairs = append(f.Pairs, Link.Link{From: from, To: to, Delta: Link.Sum{Phi: int(d[0]), Theta: int(d[1]), R: int(d[2]), S: int(d[3])}})
	}
	return f, nil
}

func putStr(b *bytes.Buffer, s string) {
	_ = binary.Write(b, binary.LittleEndian, uint16(len(s)))
	b.WriteString(s)
}

func getStr(r io.Reader) (string, error) {
	var n uint16
	if err := binary.Read(r, binary.LittleEndian, &n); err != nil {
		return "", err
	}
	b := make([]byte, n)
	_, err := io.ReadFull(r, b)
	return string(b), err
}

func (p *Pairs) save() {
	if p.file == "" || len(p.places) == 0 {
		return
	}
	if err := WriteFile(p.file, File{Places: p.places, Pairs: p.pairs}); err != nil {
		p.trace.breadcrumb("pairs-file-write", err.Error(), Link.Vec3{})
	}
}
