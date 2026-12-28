const TICK = Math.PI / 6;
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
const endOf = (place, { now, change, ref }) => plus(place, arrowOf(plus(now, change), ref));
const staysTogether = ([e4, e9], a, b) => e4.every((x, i) => Math.abs(x - e9[i]) < 1e-9) && a.change[2] === 0 && b.change[2] === 0;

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

const picture = (title, math, a, b) => {
  const four = [0, 0, 0], five = arrowOf(a.now, a.ref), nine = less(five, arrowOf(b.now, b.ref));
  const ends = [endOf(four, a), endOf(nine, b)], together = staysTogether(ends, a, b), { flat, depth } = camera(four, nine);
  const u = times(nine, 1 / long(nine)), m = times(u, five.reduce((s, x, i) => s + x * u[i], 0)), h = less(five, m), w = cross(u, h);
  const rim = Array.from({ length: 73 }, (_, i) => plus(m, plus(times(h, Math.cos(i * TICK / 6)), times(w, Math.sin(i * TICK / 6)))));
  const side = (p) => (depth(p) >= depth(m) ? `stroke-width="2.5"` : `stroke-width="1.5" stroke-dasharray="4 4"`);
  const round = rim.slice(1).map((p, i) => `<polyline points="${points([rim[i], p].map(flat))}" fill="none" stroke="#a0a0a8" ${side(p)}/>`).join("");
  const seen = [four, nine, ...ends, ...rim].map(flat), mid = [0, 1].map((i) => seen.map((p) => p[i])).map((v) => (Math.min(...v) + Math.max(...v)) / 2 - 195);
  const line = (from, to, colour, dotted, width) => arrow(flat(from), less(flat(to), flat(from)), colour, dotted, width);
  const refs = [[four, a.ref], [nine, b.ref]].map(([n, ref]) => line(n, plus(n, arrowOf([0, 0, 1], ref)), "#c9a400", false, 2)).join("");
  const arms = [[four, 1, ends[0]], [nine, 2, ends[1]]].map(([n, k, end]) => line(n, five, COL[k], false, 4) + line(n, end, COL[k], true, 4)).join("");
  const says = together ? "The test is true: played." : "The test is false: not played. “4 → 5 and 9 → 5 would not both stay on 5.”";
  return `<div><div class="cap"><b>${title}</b><br>${math}<br>${says}</div>
    <svg class="stage" viewBox="${mid.map((v) => v.toFixed(0)).join(" ")} 390 390" role="img" aria-label="${title}. ${says}">
    ${round}<polyline points="${points([four, nine].map(flat))}" stroke="#8e8e93" stroke-width="1.5" stroke-dasharray="2 5"/>${refs}${arms}
    ${(together ? [ends[0]] : ends).map((p) => dot(flat(p), "5", true)).join("")}${dot(flat(four), "4")}${dot(flat(nine), "9")}${dot(flat(five), "5")}</svg></div>`;
};

const pair = (now, change, ref) => ({ now, change, ref });
document.getElementById("cone-pictures").innerHTML = `<div class="cones">${[
  picture("Refs up, equal sides", "Δφ₉ = −Δφ₄, Δθ₉ = −Δθ₄, Δr = 0", pair([1, 0, 3], [2, 2, 0], [0, 0]), pair([-1, 0, 3], [-2, -2, 0], [0, 0])),
  picture("Refs along the line from 4 to 9", "Δφ₄ = Δφ₉ = 0, Δθ₄ = Δθ₉, Δr = 0", pair([2, 6, 3], [0, -3, 0], [3, 0]), pair([4, 6, 3], [0, -3, 0], [3, 0])),
  picture("Refs pointing at each other, 9 lower than 4", "Δφ₄ = Δφ₉ = 0, Δθ₉ = −Δθ₄, Δr = 0", pair([2, 6, 3], [0, -3, 0], [4, 0]), pair([2, -2, 3], [0, 3, 0], [-2, 2])),
  picture("Sides that are not equal, refs along the line", "Δφ₄ = Δφ₉ = 0, Δθ₄ = Δθ₉, Δr = 0", pair([1, 6, 3], [0, -3, 0], [3, 0]), pair([3, 6, 1.5], [0, -3, 0], [3, 0])),
  picture("Refs up, only φ reversed", "Δφ₉ = −Δφ₄, Δθ₄ = Δθ₉ = 0, Δr = 0", pair([1, 0, 3], [1, 0, 0], [0, 0]), pair([-1, 0, 3], [-1, 0, 0], [0, 0])),
].join("")}</div>`;
