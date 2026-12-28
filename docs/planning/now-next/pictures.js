const TICK = Math.PI / 6;
const COL = ["#007aff", "#e08a1e", "#34c759", "#af52de"];
const plus = (a, b) => a.map((x, i) => x + b[i]);
const less = (a, b) => a.map((x, i) => x - b[i]);
const times = (a, k) => a.map((x) => x * k);
const long = (a) => Math.hypot(...a);
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const arrowOf = ([phi, theta, r], [refPhi, refTheta]) => {
  const turn = (x) => ((x % 12) + 12) % 12, flips = turn(phi) > 6 && Math.abs(turn(phi) - turn(theta)) < 1e-9;
  const p = phi * TICK, t = ((flips ? -theta : theta) + refTheta) * TICK, f = refPhi * TICK;
  return [
    r * (Math.sin(p) * Math.cos(t) * Math.cos(f) + Math.cos(p) * Math.sin(f)),
    r * (Math.cos(p) * Math.cos(f) - Math.sin(p) * Math.cos(t) * Math.sin(f)),
    r * Math.sin(p) * Math.sin(t),
  ];
};

const line = (p, q, colour, dotted, width) => {
  const v = less(q, p), u = times(v, 1 / (long(v) || 1)), b = less(q, times(u, 17));
  const head = [q, [b[0] - u[1] * 6, b[1] + u[0] * 6], [b[0] + u[1] * 6, b[1] - u[0] * 6]].map((x) => x.map((y) => y.toFixed(1)).join(",")).join(" ");
  return `<line x1="${p[0]}" y1="${p[1]}" x2="${b[0]}" y2="${b[1]}" stroke="${colour}" stroke-width="${width}" ${dotted ? `stroke-dasharray="1 9" stroke-linecap="round"` : ""}/>`
    + `<polygon points="${head}" fill="${dotted ? "#fff" : colour}" stroke="${colour}" stroke-width="2"/>`;
};
const node = (p, name, colour, dashed) => `<circle cx="${p[0]}" cy="${p[1]}" r="14" fill="${dashed ? "#fff" : "#e3e7ea"}" stroke="${colour}" stroke-width="3" ${dashed ? `stroke-dasharray="4 3"` : ""}/>
  <text x="${p[0]}" y="${p[1] + 5}" text-anchor="middle" font-size="14" font-weight="600" fill="#1c1c1e">${name}</text>`;
const card = (title, text, box, inner) => `<div><div class="cap"><b>${title}</b><br>${text}</div>
  <svg class="stage" viewBox="${box}" role="img" aria-label="${title}. ${text.replace(/<span.*<\/span>/, "").replace(/<br>/g, ". ")}">${inner}</svg></div>`;
const show = (id, cards) => { document.getElementById(id).innerHTML = cards.join(""); };

const PAIRS = [["4", "5"], ["5", "9"], ["9", "4"]], NONE = [0, 0];
const triangle = (changes) => {
  const s = { at: { 4: [0, 0, 0] }, now: [[1, 0, 3], [5, 0, 3], [9, 0, 3]], changes, played: 0 };
  s.at[5] = arrowOf(s.now[0], NONE);
  s.at[9] = plus(s.at[5], arrowOf(s.now[1], NONE));
  return s;
};
const nextOf = (s, i) => plus(s.now[i], s.changes[i]);
const place = (s, i) => { s.at[PAIRS[i][1]] = plus(s.at[PAIRS[i][0]], arrowOf(s.now[i], NONE)); };
const play = (s) => {
  PAIRS.forEach((_, i) => {
    s.now[i] = nextOf(s, i);
    place(s, i);
  });
  s.played += 1;
};
const reset = (s) => {
  for (; s.played > 0; s.played -= 1) {
    for (let i = PAIRS.length - 1; i >= 0; i -= 1) s.now[i] = less(s.now[i], s.changes[i]);
  }
  PAIRS.forEach((_, i) => place(s, i));
};
const nextEnds = (s) => {
  const at = { ...s.at };
  return PAIRS.map(([a, b], i) => {
    const from = at[a];
    at[b] = plus(from, arrowOf(nextOf(s, i), NONE));
    return [from, at[b]];
  });
};
const drawTriangle = (s, title, text, dotted = true, atEnd = false) => {
  const flat = ([x, y]) => [x * 52, -y * 52], start = (i) => s.at[PAIRS[i][0]];
  const ends = (i, v) => [flat(start(i)), flat(plus(start(i), arrowOf(v, NONE)))];
  const nodes = PAIRS.map(([a], i) => node(flat(s.at[a]), "", COL[i])).join("");
  const now = PAIRS.map((_, i) => line(...ends(i, s.now[i]), COL[i], false, 4)).join("");
  const nexts = nextEnds(s).map((e) => e.map(flat)), moved = ([, end], i) => long(less(end, flat(s.at[PAIRS[i][1]]))) > 0.01;
  const last = atEnd ? [nexts[2][1], plus(nexts[2][1], flat(arrowOf(plus(nextOf(s, 0), s.changes[0]), NONE)))] : [];
  const final = atEnd ? line(...last, COL[0], false, 4).replace("/>", ` stroke-dasharray="14 7"/>`) : "";
  const next = dotted ? nexts.map((e, i) => line(...e, COL[i], true, 4)).join("")
    + nexts.map((e, i) => (moved(e, i) ? node(e[1], PAIRS[i][1], COL[(i + 1) % 3], true) : "")).join("") : "";
  const names = PAIRS.map(([a]) => flat(s.at[a])).map(([x, y], i) => `<text x="${x}" y="${y + 8}" text-anchor="middle" font-size="24" font-weight="700" fill="#1c1c1e"
    stroke="#fff" stroke-width="5" paint-order="stroke">${PAIRS[i][0]}</text>`).join("");
  const tips = PAIRS.flatMap((_, i) => [...ends(i, s.now[i]), ...nexts[i]]).concat(last), side =(k, pick, room) => pick(...tips.map((p) => p[k] + room));
  const left = Math.min(-125, side(0, Math.min, -30)), top = Math.min(-240, side(1, Math.min, -30));
  const size = Math.max(285 - left, 170 - top, side(0, Math.max, 30) - left, side(1, Math.max, 30) - top);
  return card(title, text, `${left} ${top} ${size} ${size}`, final + nodes + now + next + names);
};

const s = triangle([[1, 0, 0], [1, 0, 0], [1, 0, 0]]), frames = [drawTriangle(s, "Before", "solid is now, dotted is next, ×0")];
play(s);
frames.push(drawTriangle(s, "After play", "each next became the now, ×1"));
play(s);
frames.push(drawTriangle(s, "After play again", "the dotted arrows show the next round, ×2"));
reset(s);
frames.push(drawTriangle(s, "After reset", "both deltas taken off, ×0"));
show("rounds", frames);

const back = (bend, end) => `<path d="M200 74 Q${bend} ${end}" fill="none" stroke="#6b6b70" stroke-width="2" stroke-dasharray="5 5"/><circle cx="${end.split(" ")[0]}" cy="${end.split(" ")[1]}" r="5" fill="#6b6b70"/>`;
const word = (x, y, t, colour, side) => `<text x="${x}" y="${y}" text-anchor="${side}" font-size="15" font-weight="600" fill="${colour}">${t}</text>`;
show("asks", [card("Node 5's links to 4 and 9", "arrows are the pairs, dashed grey lines are 5's links back, each with its pair's task", "0 20 400 260",
  line([70, 240], [200, 60], COL[0], false, 4) + line([330, 240], [200, 60], COL[1], false, 4) + back("190 200", "92 236") + back("210 200", "308 236")
  + node([70, 240], "4", COL[0]) + node([330, 240], "9", COL[1]) + node([200, 60], "5", "#6b6b70")
  + word(112, 150, "4 → 5", COL[0], "end") + word(288, 150, "9 → 5", COL[1], "start"))]);

const YAW = 0.42, PITCH = 0.36, K = 62, LEVEL = Math.atan(Math.tan(YAW) * Math.sin(PITCH));
const camera = (nine) => {
  const k = Math.atan2(nine[1], nine[0]);
  const local = ([x, y, z]) => [x * Math.cos(k) + y * Math.sin(k), y * Math.cos(k) - x * Math.sin(k), z];
  const away = ([x, , z]) => z * Math.cos(YAW) - x * Math.sin(YAW);
  const flat = (p) => {
    const q = local(p), X = (q[0] * Math.cos(YAW) + q[2] * Math.sin(YAW)) * K, w = LEVEL - k;
    const Y = -(q[1] * Math.cos(PITCH) - away(q) * Math.sin(PITCH)) * K;
    return [X * Math.cos(w) - Y * Math.sin(w), X * Math.sin(w) + Y * Math.cos(w)];
  };
  return { flat, depth: (p) => away(local(p)) * Math.cos(PITCH) + local(p)[1] * Math.sin(PITCH) };
};
const curve = (nine, five, { flat, depth }) => {
  const u = times(nine, 1 / long(nine)), m = times(u, five.reduce((t, x, i) => t + x * u[i], 0)), h = less(five, m), w = cross(u, h);
  const rim = Array.from({ length: 73 }, (_, i) => plus(m, plus(times(h, Math.cos(i * TICK / 6)), times(w, Math.sin(i * TICK / 6)))));
  const far = (p) => (depth(p) < depth(m) ? `stroke-width="1.5" stroke-dasharray="4 4"` : `stroke-width="2.5"`);
  const drawn = rim.slice(1).map((p, i) => {
    const [a, b] = [flat(rim[i]), flat(p)];
    return `<line x1="${a[0]}" y1="${a[1]}" x2="${b[0]}" y2="${b[1]}" stroke="#a0a0a8" ${far(p)}/>`;
  }).join("");
  return { rim, drawn };
};
const test = (title, math, a, b) => {
  const four = [0, 0, 0], five = arrowOf(a.now, a.ref), nine = less(five, arrowOf(b.now, b.ref)), view = camera(nine), { flat } = view;
  const ends = [[four, a], [nine, b]].map(([at, p]) => plus(at, arrowOf(plus(p.now, p.change), p.ref)));
  const passes = long(less(...ends)) < 1e-9 && a.change[2] === 0 && b.change[2] === 0, { rim, drawn } = curve(nine, five, view);
  const seen = [four, nine, ...ends, ...rim].map(flat), corner = [0, 1].map((i) => {
    const v = seen.map((p) => p[i]);
    return ((Math.min(...v) + Math.max(...v)) / 2 - 195).toFixed(0);
  });
  const refs = [[four, a.ref], [nine, b.ref]].map(([at, ref]) => line(flat(at), flat(plus(at, arrowOf([0, 0, 1], ref))), "#c9a400", false, 2)).join("");
  const arms = [[four, 0], [nine, 1]].map(([at, i]) => line(flat(at), flat(five), COL[i], false, 4) + line(flat(at), flat(ends[i]), COL[i], true, 4)).join("");
  const next = (passes ? [ends[0]] : ends).map((p) => node(flat(p), "5", "#1c1c1e", true)).join("");
  return card(title, `${math}<br>${passes ? "true: played" : "false: not played, with a message"}`, `${corner.join(" ")} 390 390`,
    drawn + refs + arms + next + node(flat(four), "4", COL[0]) + node(flat(nine), "9", COL[1]) + node(flat(five), "5", "#6b6b70"));
};
const pair = (now, change, ref) => ({ now, change, ref });
show("tests", [
  test("Refs up, equal sides", "Δφ₉ = −Δφ₄, Δθ₉ = −Δθ₄, Δr = 0<br>sin(φ₄ + Δφ₄) cos Δθ₄ = sin φ₄", pair([1, 0, 3], [2, 2, 0], [0, 0]), pair([-1, 0, 3], [-2, -2, 0], [0, 0])),
  test("Refs along the line from 4 to 9", "Δφ₄ = Δφ₉ = 0, Δθ₄ = Δθ₉, Δr = 0", pair([2, 6, 3], [0, -3, 0], [3, 0]), pair([4, 6, 3], [0, -3, 0], [3, 0])),
  test("Refs pointing at each other, 9 lower", "Δφ₄ = Δφ₉ = 0, Δθ₉ = −Δθ₄, Δr = 0", pair([2, 6, 3], [0, -3, 0], [4, 0]), pair([2, -2, 3], [0, 3, 0], [-2, 2])),
  test("Refs up, only φ reversed", "Δφ₉ = −Δφ₄, Δθ₄ = Δθ₉ = 0, Δr = 0", pair([1, 0, 3], [1, 0, 0], [0, 0]), pair([-1, 0, 3], [-1, 0, 0], [0, 0])),
]);
show("tests-across", [
  test("4's ref up, 9's ref down", "Δφ₉ = −Δφ₄, Δθ₉ = Δθ₄", pair([1, 0, 3], [2, 2, 0], [0, 0]), pair([5, 0, 3], [-2, 2, 0], [6, 0])),
  test("Both refs and the line tilted", "Δφ₉ = −Δφ₄, Δθ₉ = −Δθ₄", pair([1, 0, 3], [2, 2, 0], [2, 0]), pair([-1, 0, 3], [-2, -2, 0], [2, 0])),
  test("Refs up, 4's also turned in θ", "Δφ₉ = −Δφ₄, Δθ₉ = −Δθ₄<br>4.ref.θ adds to θ₄, so the changes are the same", pair([1, -3, 3], [2, 2, 0], [0, 3]), pair([-1, 0, 3], [-2, -2, 0], [0, 0])),
]);
show("tests-along", [
  test("Both along the line, different r", "Δφ₄ = Δφ₉ = 0, Δθ₉ = Δθ₄", pair([3, 6, 2], [0, -4, 0], [3, 0]), pair([5, 6, 4], [0, -4, 0], [3, 0])),
  test("4's ref up, 9's along the line", "Δφ₉ = 0<br>sin(φ₄ + Δφ₄) cos Δθ₄ = sin φ₄<br>cos(φ₄ + Δφ₄) = cos φ₄ cos Δθ₉<br>sin(φ₄ + Δφ₄) sin Δθ₄ = −cos φ₄ sin Δθ₉", pair([1, 0, 3], [2, 2, 0], [0, 0]), pair([4, 6, 3], [0, -3, 0], [3, 0])),
  test("4's ref tilted, 9's along the line", "Δφ₉ = 0<br>sin 4.ref.φ cos(φ₄ + Δφ₄) + cos 4.ref.φ sin(φ₄ + Δφ₄) cos(θ₄ + Δθ₄) = sin 4.ref.φ cos φ₄ + cos 4.ref.φ sin φ₄ cos θ₄<br>cos 4.ref.φ cos(φ₄ + Δφ₄) − sin 4.ref.φ sin(φ₄ + Δφ₄) cos(θ₄ + Δθ₄) = (cos 4.ref.φ cos φ₄ − sin 4.ref.φ sin φ₄ cos θ₄) cos Δθ₉<br>sin(φ₄ + Δφ₄) sin(θ₄ + Δθ₄) = −(cos 4.ref.φ cos φ₄ − sin 4.ref.φ sin φ₄ cos θ₄) sin Δθ₉", pair([1, 6, 2], [2, -3, 0], [1, 0]), pair([5, 6, 4], [0, -3, 0], [3, 0])),
]);
