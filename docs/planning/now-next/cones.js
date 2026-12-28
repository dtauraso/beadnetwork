const TICK = Math.PI / 6, YAW = 0.42, PITCH = 0.36, K = 62, FAR = 3, LEVEL = Math.atan(Math.tan(YAW) * Math.sin(PITCH));
const spin = (k, [x, y]) => [x * Math.cos(k) - y * Math.sin(k), x * Math.sin(k) + y * Math.cos(k)];
const depthOf = ([x, y, z]) => (z * Math.cos(YAW) - x * Math.sin(YAW)) * Math.cos(PITCH) + y * Math.sin(PITCH);
const flat = (tilt, [x, y, z]) => {
  const u = x * Math.cos(YAW) + z * Math.sin(YAW), d = z * Math.cos(YAW) - x * Math.sin(YAW);
  return spin((tilt - 3) * TICK + LEVEL, [u * K, -(y * Math.cos(PITCH) - d * Math.sin(PITCH)) * K]);
};
const FOUR = [0, 0, 0], NINE = [FAR, 0, 0];
const plus = (a, b) => a.map((x, i) => x + b[i]);
const less = (a, b) => a.map((x, i) => x - b[i]);
const along = ([r, phi, theta]) => {
  const out = r * Math.sin(phi * TICK);
  return [r * Math.cos(phi * TICK), -out * Math.cos(theta * TICK), out * Math.sin(theta * TICK)];
};
const steps = (from, to, n) => Array.from({ length: n + 1 }, (_, i) => from + (to - from) * i / n);
const path = (ps) => ps.map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ");
const hull = (ps) => {
  const s = [...ps].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const half = (list) => list.reduce((h, p) => {
    while (h.length > 1 && (h.at(-1)[0] - h.at(-2)[0]) * (p[1] - h.at(-2)[1]) - (h.at(-1)[1] - h.at(-2)[1]) * (p[0] - h.at(-2)[0]) <= 0) h.pop();
    return [...h, p];
  }, []);
  return [...half(s).slice(0, -1), ...half([...s].reverse()).slice(0, -1)];
};
const label = (p, t, colour, size) => `<text x="${p[0].toFixed(1)}" y="${p[1].toFixed(1)}" text-anchor="middle" font-size="${size}" font-weight="600" fill="${colour}" stroke="#fff" stroke-width="4" paint-order="stroke">${t}</text>`;
const ball = (p, t) => `<circle cx="${p[0]}" cy="${p[1]}" r="13" fill="#e3e7ea" stroke="#6b6b70" stroke-width="2.5"/>${label([p[0], p[1] + 5], t, "#3a3a3c", 14)}`;
const change = (from, to) => [["φ", 1], ["θ", 2], ["r", 0]].map(([k, i]) => {
  const n = Math.round((to[i] - from[i]) * 100) / 100 || 0;
  return `${k} ${n > 0 ? "+" : ""}${String(n).replace("-", "−")}`;
}).join(", ");

const pair = (p4, p9, theta) => [p9, p4].map((p, i) => [FAR * Math.sin(p * TICK) / Math.sin((p9 - p4) * TICK), [p4, p9][i], theta]);
const fiveOf = ([a, b]) => {
  const five = plus(FOUR, along(a)), gap = Math.hypot(...less(five, plus(NINE, along(b))));
  if (gap > 1e-6) throw new Error(`cones.js fiveOf: the arrows end ${gap} apart, so 5 is not on both of them`);
  return five;
};
const curve = (tilt, [[r, phi]], colour) => {
  const rim = steps(0, 12, 72).map((t) => along([r, phi, t])), middle = depthOf(along([r * Math.cos(phi * TICK), 0, 0]));
  return rim.slice(1).map((p, i) => {
    const [a, b] = [rim[i], p].map((q) => flat(tilt, q)), front = depthOf(p) >= middle;
    return front || i % 3 === 0 ? `<line x1="${a[0].toFixed(1)}" y1="${a[1].toFixed(1)}" x2="${b[0].toFixed(1)}" y2="${b[1].toFixed(1)}" stroke="${colour}" stroke-width="${front ? 2 : 1.5}"/>` : "";
  }).join("");
};
const cones = (tilt, [[r, phi]]) => {
  const rim = steps(0, 12, 48).map((t) => flat(tilt, along([r, phi, t])));
  return [[FOUR, COL[1]], [NINE, COL[2]]].map(([at, c]) => `<polygon points="${path(hull([flat(tilt, at), ...rim]))}" fill="${c}" fill-opacity="0.1"/>`).join("");
};
const arms = (tilt, five, dotted) => [[FOUR, COL[1]], [NINE, COL[2]]].map(([at, c]) => {
  const o = flat(tilt, at), e = flat(tilt, five);
  return arrow(o, [e[0] - o[0], e[1] - o[1]], c, dotted, 4);
}).join("");

const example = (title, tilt, p4, p9) => {
  const at = (t) => pair(p4 - t, p9 + t, 6 + 2 * t), now = at(0), next = at(1), way = steps(0, 1, 30).map((t) => flat(tilt, fiveOf(at(t))));
  const seen = [FOUR, NINE, ...steps(0, 12, 48).map((t) => along([now[0][0], now[0][1], t]))].map((p) => flat(tilt, p));
  const [xs, ys] = [0, 1].map((i) => seen.map((p) => p[i])), x = Math.min(...xs), y = Math.min(...ys), w = Math.max(...xs) - x, h = Math.max(...ys) - y;
  const size = 380, box = [x + w / 2 - size / 2, y + h / 2 - size / 2, size, size].map((v) => v.toFixed(0)).join(" ");
  const [n, m] = [now, next].map((s) => flat(tilt, fiveOf(s))), [four, nine] = [FOUR, NINE].map((p) => flat(tilt, p));
  return `<div><div class="cap"><b>${title}</b><br>4 → 5: ${change(now[0], next[0])}<br>9 → 5: ${change(now[1], next[1])}</div>
    <svg class="stage" viewBox="${box}" role="img" aria-label="${title} 5 moves from where the solid arrows meet to where the dotted arrows meet">
    ${cones(tilt, now)}${curve(tilt, now, "#b9b9c0")}${curve(tilt, next, "#b9b9c0")}
    <line x1="${four[0]}" y1="${four[1]}" x2="${nine[0]}" y2="${nine[1]}" stroke="#8e8e93" stroke-width="1.5" stroke-dasharray="4 4"/>
    ${arms(tilt, fiveOf(now), false)}${arms(tilt, fiveOf(next), true)}<polyline points="${path(way)}" fill="none" stroke="#1c1c1e" stroke-width="4" stroke-linecap="round"/>
    <circle cx="${m[0]}" cy="${m[1]}" r="13" fill="#fff" stroke="#1c1c1e" stroke-width="2.5" stroke-dasharray="4 3"/>${label([m[0], m[1] + 5], "5", "#1c1c1e", 14)}
    ${ball(four, "4")}${ball(nine, "9")}${ball(n, "5")}</svg></div>`;
};

document.getElementById("cone-pictures").innerHTML = `<div class="cones">${[
  example("9 beside 4", 3, 2, 4),
  example("9 below and to the side of 4", 4.2, 2, 4),
  example("9 above 4", 0, 2, 4),
  example("Sides that are not equal", 2.5, 2, 4.5),
].join("")}</div>`;
