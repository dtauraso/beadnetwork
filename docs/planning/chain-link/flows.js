const fH = (s) => 80 + 34 * s.split("\n").length;

function fStack(x, w, items, y0 = 0, gap = 120) {
  const boxes = [], arrows = [];
  let y = y0;
  items.forEach((it, i) => {
    if (i % 2 === 1) {
      return;
    }
    const [t, s, k] = it, h = fH(s);
    if (i > 0) {
      const a = items[i - 1];
      arrows.push({ p: [[x + 60, y - gap], [x + 60, y]], t: a.t, add: a.add, ly: -10 - 16 * (a.t.split("\n").length - 1) });
    }
    boxes.push([x, y, w, h, t, s, k]);
    y += h + gap;
  });
  return { boxes, arrows, end: y - gap };
}

const card1 = ["Links card", "＋1φ on a→b", "view"];

const mk = fStack(0, 640, [
  ["links list", "+ the ＋ from b row (mockup B)", "view"], { t: "tap" },
  ["Builder.Model", "+ chain(from: a→b)", "view"], { t: "calls" },
  ["Dispatch.addLinkNode", "places node c from b\nadds link b→c\n+ with chainedFrom a→b", "view"], { t: "then Builder.Model\ncalls reload()" },
  ["ContentView.reload", "stops every pair task\nloads the scene again", "view"], { t: "calls" },
  ["Startup.load", "reads the files\nstarts a task for each pair\n+ sends a→b .chain(b→c's inbox)", "view"], { t: ".chain(b→c's inbox)", add: true },
  ["pair a→b", "a: polar · ref\na→b: Δφ Δθ r s\nb: polar\n+ chained: b→c's inbox", "task"],
]);
const dsp = mk.boxes[2], ld = mk.boxes[4];
dDiagram("dm", [...mk.boxes, [800, dsp[1], 400, dsp[3], "files", "c/node.json\nc/in/b.json\n+ chainedFrom: a→b", "file"]], [
  ...mk.arrows,
  { p: [[640, dsp[1] + 90], [800, dsp[1] + 90]], t: "writes", lx: -40, ly: -14 },
  { p: [[1000, dsp[1] + dsp[3]], [1000, ld[1] + 90], [640, ld[1] + 90]], t: "reads", at: 1, lx: 20, ly: -14 },
]);

const tod = fStack(0, 520, [
  card1, { t: ".amount" },
  ["pair a→b", "a: polar · ref\nb: b₀ → b₁", "task"], { t: ".at(b, b₁)" },
  ["Package.Live", "b's file: b₁", "view"],
], 60);
const stale = [0, tod.end + 90, 520, fH("x\nx\nx"), "pair b→c", "!b: still b₀\nb→c: w\n!c: c₀ = b₀ + w", "task"];
const pro = fStack(680, 520, [
  card1, { t: ".amount" },
  ["pair a→b", "a: polar · ref\nb: b₀ → b₁", "task"], { t: ".from(b₁)", add: true },
  ["pair b→c", "+ b: b₀ → b₁\nb→c: w\n+ c: c₀ → c₁ = b₁ + w", "task"], { t: ".from(c₁)", add: true },
  ["pair c→d", "+ c: c₀ → c₁\nc→d: u\n+ d: d₀ → d₁ = c₁ + u", "task"],
], 60);
dDiagram("d", [...tod.boxes, stale, ...pro.boxes], [...tod.arrows, ...pro.arrows],
  [[0, 20, "today: b→c is not told"], [680, 20, "proposed"]]);

const sv = (x, n, end, at) => fStack(x, 420, [["pair " + n, `${end}: ${end}₀ → ${end}₁`, "task"], { t: `.at(${end}, ${end}₁)` },
  ["Package.Live", `${end}'s file: ${end}₁`, "view"]], at);
const s1 = sv(0, "a→b", "b", 60), s2 = sv(520, "b→c", "c", 60);
const wr = fStack(1100, 480, [["Startup.load", "starts the pairs", "view"], { t: ".chain(b→c's inbox)", add: true },
  ["pair a→b", "+ chained: b→c's inbox", "task"]], 60);
dDiagram("dv", [...s1.boxes, ...s2.boxes, ...wr.boxes], [...s1.arrows, ...s2.arrows, ...wr.arrows],
  [[0, 20, "each pair saves only its own end, as today"], [1100, 20, "wiring"]]);
