const TICK = Math.PI / 6;
const plus = (a, b) => a.map((x, i) => x + b[i]);
const less = (a, b) => a.map((x, i) => x - b[i]);
const times = (a, k) => a.map((x) => x * k);
const long = (a) => Math.hypot(...a);
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const refsTurn = ([p, t], [x, y, z]) => {
  const c = Math.cos(t * TICK), s = Math.sin(t * TICK), C = Math.cos(p * TICK), S = Math.sin(p * TICK), u = x * c - z * s;
  return [u * C + y * S, y * C - u * S, x * s + z * c];
};
const refsUndo = ([p, t], [x, y, z]) => {
  const c = Math.cos(t * TICK), s = Math.sin(t * TICK), C = Math.cos(p * TICK), S = Math.sin(p * TICK), u = x * C - y * S;
  return [u * c + z * s, x * S + y * C, z * c - u * s];
};
const near = (x) => ((x + 6) % 12 + 12) % 12 - 6;
const read = (refs, v, was) => {
  const w = refsUndo(refs, v), r = long(w), p = Math.acos(w[1] / r) / TICK, t = Math.atan2(w[2], w[0]) / TICK;
  const far = (q) => Math.abs(near(q[0] - was[0])) + Math.abs(near(q[1] - was[1]));
  const [q] = [[p, t], [-p, t + 6]].sort((a, b) => far(a) - far(b));
  return [was[0] + near(q[0] - was[0]), was[1] + near(q[1] - was[1]), r];
};
const curveOf = (four, nine, five) => {
  const D = long(less(nine, four)), r4 = long(less(five, four)), r9 = long(less(five, nine)), u = times(less(nine, four), 1 / D);
  const x = (D * D + r4 * r4 - r9 * r9) / (2 * D), h = Math.sqrt(r4 * r4 - x * x), m = plus(four, times(u, x));
  const a = times(less(five, m), 1 / h), b = cross(u, a);
  return { m, h, at: (t) => plus(m, plus(times(a, h * Math.cos(t * TICK)), times(b, h * Math.sin(t * TICK)))) };
};
const walk = ({ four, nine, five, refs4, refs9, was9 }, end, n) => {
  const { at } = curveOf(four, nine, five), out = [];
  let p4 = [1, 0], p9 = was9;
  for (let i = 0; i <= n; i += 1) {
    const now = at(end * i / n);
    p4 = read(refs4, less(now, four), p4);
    p9 = read(refs9, less(now, nine), p9);
    const gap = long(less(plus(four, refsTurn(refs4, polar(p4))), plus(nine, refsTurn(refs9, polar(p9)))));
    if (gap > 1e-6) throw new Error(`cones.js walk: the arrows end ${gap} apart, so φ, θ and r did not keep 5 on both of them`);
    out.push({ now, p4, p9 });
  }
  return out;
};
const polar = ([p, t, r]) => [r * Math.sin(p * TICK) * Math.cos(t * TICK), r * Math.cos(p * TICK), r * Math.sin(p * TICK) * Math.sin(t * TICK)];

const YAW = 0.42, PITCH = 0.36, K = 62, LEVEL = Math.atan(Math.tan(YAW) * Math.sin(PITCH));
const camera = (four, nine) => {
  const [ux, uy] = times(less(nine, four), 1 / long(less(nine, four))), k = Math.atan2(uy, ux);
  const local = ([x, y, z]) => [x * Math.cos(k) + y * Math.sin(k), y * Math.cos(k) - x * Math.sin(k), z];
  const flat = (p) => {
    const [x, y, z] = local(p), X = (x * Math.cos(YAW) + z * Math.sin(YAW)) * K, d = z * Math.cos(YAW) - x * Math.sin(YAW);
    const Y = -(y * Math.cos(PITCH) - d * Math.sin(PITCH)) * K, w = LEVEL - k;
    return [X * Math.cos(w) - Y * Math.sin(w), X * Math.sin(w) + Y * Math.cos(w)];
  };
  const depth = (p) => {
    const [x, y, z] = local(p);
    return (z * Math.cos(YAW) - x * Math.sin(YAW)) * Math.cos(PITCH) + y * Math.sin(PITCH);
  };
  return { flat, depth };
};
const points = (ps) => ps.map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ");
const dot = (p, t, next) => `<circle cx="${p[0]}" cy="${p[1]}" r="13" fill="${next ? "#fff" : "#e3e7ea"}" stroke="${next ? "#1c1c1e" : "#6b6b70"}" stroke-width="2.5" ${next ? `stroke-dasharray="4 3"` : ""}/>
  <text x="${p[0]}" y="${p[1] + 5}" text-anchor="middle" font-size="14" font-weight="600" fill="#1c1c1e">${t}</text>`;
const num = (x) => String(Math.round(x * 100) / 100 || 0).replace("-", "−");
const plusNum = (x) => (Math.round(x * 100) > 0 ? "+" : "") + num(x);
const changed = (a, b) => `φ ${plusNum(b[0] - a[0])}, θ ${plusNum(b[1] - a[1])}, r ${plusNum(b[2] - a[2])}`;

const picture = (title, o, end) => {
  const way = walk(o, end, 60), first = way[0], last = way.at(-1), { flat, depth } = camera(o.four, o.nine), { m, at } = curveOf(o.four, o.nine, o.five);
  const rim = Array.from({ length: 73 }, (_, i) => at(i / 6)), middle = depth(m);
  const side = (p) => (depth(p) >= middle ? `stroke-width="2.5"` : `stroke-width="1.5" stroke-dasharray="4 4"`);
  const round = rim.slice(1).map((p, i) => `<polyline points="${points([rim[i], p].map(flat))}" fill="none" stroke="#a0a0a8" ${side(p)}/>`).join("");
  const seen = [o.four, o.nine, ...rim].map(flat), [xs, ys] = [0, 1].map((i) => seen.map((p) => p[i]));
  const mid = [xs, ys].map((v) => (Math.min(...v) + Math.max(...v)) / 2 - 195);
  const refs = [[o.four, o.refs4], [o.nine, o.refs9]].map(([n, r]) => [n, plus(n, refsTurn(r, [0, 1, 0]))].map(flat)).map(([a, b]) => arrow(a, less(b, a), "#c9a400", false, 2)).join("");
  const arms = (five, next) => [[o.four, COL[1]], [o.nine, COL[2]]].map(([n, c]) => arrow(flat(n), less(flat(five), flat(n)), c, next, 4)).join("");
  return `<div><div class="cap"><b>${title}</b><br>4 → 5: ${changed(first.p4, last.p4)}<br>9 → 5: ${changed(first.p9, last.p9)}</div>
    <svg class="stage" viewBox="${mid.map((v) => v.toFixed(0)).join(" ")} 390 390" role="img" aria-label="${title}: 5 moves along the one curve">
    ${round}<polyline points="${points([o.four, o.nine].map(flat))}" stroke="#8e8e93" stroke-width="1.5" stroke-dasharray="2 5"/>${refs}
    ${arms(first.now, false)}${arms(last.now, true)}<polyline points="${points(way.map((w) => flat(w.now)))}" fill="none" stroke="#1c1c1e" stroke-width="4"/>
    ${dot(flat(last.now), "5", true)}${dot(flat(o.four), "4")}${dot(flat(o.nine), "9")}${dot(flat(first.now), "5")}</svg></div>`;
};

const UP = 1.5 * Math.sqrt(3), STEP1 = { four: [0, 0, 0], nine: [3, 0, 0], five: [1.5, UP, 0], refs4: [0, 0], refs9: [0, 0], was9: [-1, 0] };
document.getElementById("cone-pictures").innerHTML = `<div class="cones">${[
  picture("Refs up, as in your step 1", STEP1, 3),
  picture("Refs along the line from 4 to 9", { ...STEP1, refs4: [3, 0], refs9: [3, 0], was9: [4, 6] }, 3),
  picture("Different refs, 9 lower than 4", { ...STEP1, nine: [2.4, -1.8, 0], five: [2.76, 1.18, 0], refs4: [1, 0], refs9: [-1, 2], was9: [1, 0] }, 3),
  picture("Sides that are not equal", { ...STEP1, five: [0.8, 2.2, 0], refs4: [0, 0], refs9: [2, 0] }, 3),
].join("")}</div>`;
