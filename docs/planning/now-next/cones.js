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
  const five = gap < 0.01 ? ball(flat(p), "5") : `${label([flat(p)[0], flat(p)[1] - 9], "4 → 5", COL[1], 13)}${label([flat(q)[0], flat(q)[1] - 9], "9 → 5", COL[2], 13)}`;
  return `<svg class="stage" viewBox="${along ? "-134 -160 394 320" : "-134 -188 394 256"}" role="img" aria-label="cones of 4 → 5 and 9 → 5, tips ${gap.toFixed(1)} apart">
    ${cone(FOUR, along, a, COL[1])}${cone(NINE, along, b, COL[2])}${arm(FOUR, along, a, COL[1])}${arm(NINE, along, b, COL[2])}
    ${ball(flat(FOUR), "4")}${ball(flat(NINE), "9")}${five}
    ${label([63, along ? 146 : 54], gap < 0.01 ? "the arrows meet at 5" : `the tips are ${gap.toFixed(1)} apart`, gap < 0.01 ? "#248a3d" : "#c4302b", 18)}</svg>`;
};
const parts = () => {
  const v = [3, 2, 5.5], arc = (list) => `<polyline points="${path(list.map(flat))}" fill="none" stroke="#1c1c1e" stroke-width="3"/>`;
  const side = steps(0, 2, 16).map((p) => link(false, 1.1, p, 5.5)), round = steps(0, 5.5, 24).map((t) => link(false, 3, 2, t));
  const spot = (w, dx, dy) => [flat(w)[0] + dx, flat(w)[1] + dy];
  return `<svg class="stage" viewBox="-150 -165 300 200" role="img" aria-label="phi, theta and r on one cone">${cone(FOUR, false, v, COL[1])}${arc(side)}${arc(round)}${arm(FOUR, false, v, COL[1])}
    <polyline points="${path([link(false, 1.5, 0, 0), link(false, 3, 2, 0)].map(flat))}" fill="none" stroke="#1c1c1e" stroke-width="1.5" stroke-dasharray="4 4"/>${label(spot(link(false, 3, 2, 0), 0, -8), "θ 0", "#6b6b70", 13)}
    ${ball([0, 0], "4")}${label(spot(side[8], -6, -8), "φ", "#1c1c1e", 17)}${label(spot(round[10], 10, 20), "θ", "#1c1c1e", 17)}${label(spot(link(false, 2.1, 2, 5.5), -8, 20), "r", "#1c1c1e", 17)}
    ${label([0, -148], "the refs' axis", "#6b6b70", 13)}</svg>`;
};
const cards = (pics) => `<div class="cones">${pics.map(([c, x]) => `<div><div class="cap">${c}</div>${x}</div>`).join("")}</div>`;

document.getElementById("cones").innerHTML = `
  <p class="lede"><b>The cone of one pair.</b> Its point is the start node and its axis is the start node's refs. φ is how wide it opens, θ is how far round the rim
  the arrow points, and r is how long the arrow is.</p>
  ${cards([["One pair's cone", parts()]])}
  <p class="lede"><b>Same refs, pointing along the line from 4 to 9.</b> The two cones face each other and share one rim, and 5 is on it. The same θ on both moves
  5 round that rim, so the arrows still meet and both sides stay 3. Reversed φ closes or opens both cones by the same amount. With no r change the
  rims move apart. With the same r change on both, the cones stay the same size, and at one amount their rims meet again.</p>
  ${cards([["Before the play", pairOf(true, [3, 2, 6], [3, 4, 6])], ["θ +2 on both", pairOf(true, [3, 2, 8], [3, 4, 8])], ["φ −1 on 4 → 5, φ +1 on 9 → 5", pairOf(true, [3, 1, 6], [3, 5, 6])], ["The same, and r −1.27 on both", pairOf(true, [FIT, 1, 6], [FIT, 5, 6])]])}
  <p class="lede"><b>Same refs, pointing up, as in your step 1.</b> The two cones stand side by side, and their rims touch only at 5. The same θ on both moves the two
  tips round different rims, so they come apart. Reversed φ opens both cones by the same amount, and with no r change the tips cross
  over. The same r change on both brings the tips together at one amount.</p>
  ${cards([["Before the play", pairOf(false, [3, 1, 0], [3, -1, 0])], ["θ +2 on both", pairOf(false, [3, 1, 2], [3, -1, 2])], ["φ +1 on 4 → 5, φ −1 on 9 → 5", pairOf(false, [3, 2, 0], [3, -2, 0])], ["The same, and r −1.27 on both", pairOf(false, [FIT, 2, 0], [FIT, -2, 0])]])}`;
