const TICK = Math.PI / 6, YAW = 0.42, PITCH = 0.36, K = 46;
const plus = (a, b) => a.map((x, i) => x + b[i]);
const flat = ([x, y, z]) => {
  const u = x * Math.cos(YAW) + z * Math.sin(YAW), d = z * Math.cos(YAW) - x * Math.sin(YAW);
  return [u * K, -(y * Math.cos(PITCH) - d * Math.sin(PITCH)) * K];
};
const less = (a, b) => a.map((x, i) => x - b[i]);
const turned = ([p, t], [x, y, z]) => {
  const c = Math.cos(t * TICK), s = Math.sin(t * TICK), C = Math.cos(p * TICK), S = Math.sin(p * TICK), u = x * c - z * s;
  return [u * C + y * S, y * C - u * S, x * s + z * c];
};
const link = (refs, r, phi, theta) => turned(refs, [
  r * Math.sin(phi * TICK) * Math.cos(theta * TICK), r * Math.cos(phi * TICK), r * Math.sin(phi * TICK) * Math.sin(theta * TICK)]);
const path = (ps) => ps.map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ");
const hull = (ps) => {
  const s = [...ps].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const half = (list) => list.reduce((h, p) => {
    while (h.length > 1 && (h.at(-1)[0] - h.at(-2)[0]) * (p[1] - h.at(-2)[1]) - (h.at(-1)[1] - h.at(-2)[1]) * (p[0] - h.at(-2)[0]) <= 0) h.pop();
    return [...h, p];
  }, []);
  return [...half(s).slice(0, -1), ...half([...s].reverse()).slice(0, -1)];
};
const steps = (from, to, n = 48) => Array.from({ length: n + 1 }, (_, i) => from + (to - from) * i / n);
const label = (p, t, colour = "#3a3a3c", size = 14) => `<text x="${p[0].toFixed(1)}" y="${p[1].toFixed(1)}" text-anchor="middle" font-size="${size}" font-weight="600" fill="${colour}" stroke="#fff" stroke-width="4" paint-order="stroke">${t}</text>`;
const ball = (p, t) => `<circle cx="${p[0]}" cy="${p[1]}" r="13" fill="#e3e7ea" stroke="#6b6b70" stroke-width="2.5"/>${label([p[0], p[1] + 5], t)}`;

const cone = (at, along, [r, phi, theta], colour) => {
  const rim = steps(0, 12).map((t) => flat(plus(at, link(along, r, phi, t)))), o = flat(at);
  const mid = flat(plus(at, link(along, r * Math.cos(phi * TICK), 0, 0)));
  return `<polygon points="${path(hull([o, ...rim]))}" fill="${colour}" fill-opacity="0.12"/><polyline points="${path(rim)}" fill="none" stroke="${colour}" stroke-width="2"/>
    <line x1="${o[0]}" y1="${o[1]}" x2="${mid[0]}" y2="${mid[1]}" stroke="${colour}" stroke-width="1.5" stroke-dasharray="4 4"/>`;
};
const arm = (at, along, [r, phi, theta], colour) => {
  const o = flat(at), e = flat(plus(at, link(along, r, phi, theta)));
  return arrow(o, [e[0] - o[0], e[1] - o[1]], colour, false, 4);
};
const change = (from, to) => [["φ", 1], ["θ", 2], ["r", 0]].map(([k, i]) => {
  const n = Math.round((to[i] - from[i]) * 100) / 100 || 0;
  return `${k} ${n > 0 ? "+" : ""}${String(n).replace("-", "−")}`;
}).join(", ");
const picture = ({ four, nine, refs4, refs9 }, a, b, box) => {
  const five = plus(four, link(refs4, ...a)), gap = Math.hypot(...less(five, plus(nine, link(refs9, ...b))));
  if (gap > 1e-6) throw new Error(`cones.js picture: the arrows end ${gap} apart, so 9 → 5 was not read from where 5 landed`);
  return `<svg class="stage" viewBox="${box}" role="img" aria-label="cones of 4 → 5 and 9 → 5, both ending at 5">
    ${cone(four, refs4, a, COL[1])}${cone(nine, refs9, b, COL[2])}${arm(four, refs4, a, COL[1])}${arm(nine, refs9, b, COL[2])}
    ${ball(flat(four), "4")}${ball(flat(nine), "9")}${ball(flat(five), "5")}</svg>`;
};
const around = (o, sides) => {
  const ps = sides.flatMap(([a, b]) => [o.four, o.nine, ...steps(0, 12).flatMap((t) => [plus(o.four, link(o.refs4, a[0], a[1], t)), plus(o.nine, link(o.refs9, b[0], b[1], t))])]).map(flat);
  const xs = ps.map((p) => p[0]), ys = ps.map((p) => p[1]), x = Math.min(...xs) - 20, y = Math.min(...ys) - 20;
  const w = Math.max(...xs) + 20 - x, h = Math.max(...ys) + 20 - y, wide = Math.max(w, h * 1.25, 330);
  return [x - (wide - w) / 2, y, wide, h].map((v) => v.toFixed(0)).join(" ");
};
const sides = (far, p4, p9) => [p9, p4].map((p) => far * Math.sin(p * TICK) / Math.sin((p9 - p4) * TICK));
const example = (title, tilt, p4, p9) => {
  const refs = [tilt, 0], o = { four: [0, 0, 0], nine: turned(refs, [0, 3, 0]), refs4: refs, refs9: refs };
  const pair = (a, b, t) => sides(3, a, b).map((r, i) => [r, [a, b][i], t]);
  const [a, b] = pair(p4, p9, 6), [a2, b2] = pair(p4 - 1, p9 + 1, 8), box = around(o, [[a, b], [a2, b2]]);
  return `<p class="lede"><b>${title}</b> 4 → 5: ${change(a, a2)}. 9 → 5: ${change(b, b2)}.</p>
    <div class="cones">${[["Before the play", a, b], ["After: 5 is on both arrows", a2, b2]].map(([c, x, y]) => `<div><div class="cap">${c}</div>${picture(o, x, y, box)}</div>`).join("")}</div>`;
};

document.getElementById("cone-pictures").innerHTML = [
  example("9 beside 4.", 3, 2, 4),
  example("9 below and to the side of 4.", 4.2, 2, 4),
  example("9 above 4.", 0, 2, 4),
  example("Sides that are not equal.", 2.5, 2, 4.5),
].join("");
