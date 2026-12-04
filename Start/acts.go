package main

import (
	"context"
	"fmt"
	"os"
	"strconv"
	"strings"

	"github.com/dtauraso/beadnetwork/Categories/Chrome/Panels/Sheet"
	clock "github.com/dtauraso/beadnetwork/Categories/Clock"
	"github.com/dtauraso/beadnetwork/Categories/Scene/Startup"
)

func playActs(ctx context.Context, inbox chan<- Startup.GestureInboxMsg, path string, tickMs int) {
	b, err := os.ReadFile(path)
	if err != nil {
		fmt.Fprintf(os.Stderr, "acts: %v\n", err)
		return
	}
	for n, line := range strings.Split(string(b), "\n") {
		f := strings.Fields(line)
		if len(f) == 0 || strings.HasPrefix(f[0], "#") {
			continue
		}
		if f[0] == "wait" {
			ticks := 1
			if len(f) > 1 {
				ticks, err = strconv.Atoi(f[1])
				if err != nil {
					fmt.Fprintf(os.Stderr, "acts: %s:%d: wait wants a number of human ticks, got %q\n", path, n+1, f[1])
					return
				}
			}
			for range ticks {
				if _, err := clock.SleepToNextHumanTick(ctx, tickMs, nil); err != nil {
					return
				}
			}
			continue
		}
		a, sign, err := parseAct(f)
		if err != nil {
			fmt.Fprintf(os.Stderr, "acts: %s:%d: %v\n", path, n+1, err)
			return
		}
		Startup.SendGestureMsgBlocking(ctx, inbox, Startup.GestureInboxMsg{Kind: Startup.GestureMsgAct, Act: a, Sign: sign})
	}
}

func parseAct(f []string) (Sheet.Act, int, error) {
	a := Sheet.Act{Op: f[0]}
	sign := 0
	for _, kv := range f[1:] {
		k, v, ok := strings.Cut(kv, "=")
		if !ok {
			return a, 0, fmt.Errorf("%q is not key=value", kv)
		}
		var err error
		switch k {
		case "node":
			a.Node = v
		case "to":
			a.To = v
		case "k":
			a.K = v
		case "i":
			a.I, err = strconv.Atoi(v)
		case "sign":
			sign, err = strconv.Atoi(v)
		default:
			return a, 0, fmt.Errorf("unknown key %q (node, to, k, i, sign)", k)
		}
		if err != nil {
			return a, 0, fmt.Errorf("%s: %v", kv, err)
		}
	}
	return a, sign, nil
}
