const TICK = Math.PI / 6, YAW = 0.42, PITCH = 0.36, K = 46;
const plus = (a, b) => a.map((x, i) => x + b[i]);
const flat = ([x, y, z]) => {
  const u = x * Math.cos(YAW) + z * Math.sin(YAW), d = z * Math.cos(YAW) - x * Math.sin(YAW);
  return [u * K, -(y * Math.cos(PITCH) - d * Math.sin(PITCH)) * K];
};
const turn = (along) => ([x, y, z]) => (along ? [y, -x, z] : [x, y, z]);
const link = (along, r, phi, theta) => turn(along)([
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
const FOUR = [0, 0, 0], NINE = [3, 0, 0], FIT = 1.5 / Math.sin(2 * TICK);
const pairOf = (along, a, b) => {
  const p = plus(FOUR, link(along, ...a)), q = plus(NINE, link(along, ...b)), gap = Math.hypot(...p.map((x, i) => x - q[i]));
  if (gap > 0.01) throw new Error(`cones.js pairOf: the arrows end ${gap.toFixed(2)} apart, so this picture breaks the list`);
  return `<svg class="stage" viewBox="-134 -170 394 330" role="img" aria-label="cones of 4 → 5 and 9 → 5, both ending at 5">
    ${cone(FOUR, along, a, COL[1])}${cone(NINE, along, b, COL[2])}${arm(FOUR, along, a, COL[1])}${arm(NINE, along, b, COL[2])}
    ${ball(flat(FOUR), "4")}${ball(flat(NINE), "9")}${ball(flat(p), "5")}</svg>`;
};
const cards = (pics) => `<div class="cones">${pics.map(([c, x]) => `<div><div class="cap">${c}</div>${x}</div>`).join("")}</div>`;

document.getElementById("cones").innerHTML = cards([
  ["Before the play", pairOf(true, [3, 2, 6], [3, 4, 6])],
  ["After: φ reversed, θ the same, r the same", pairOf(true, [FIT, 1, 8], [FIT, 5, 8])],
]);
