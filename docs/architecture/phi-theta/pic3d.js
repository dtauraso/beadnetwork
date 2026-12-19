const { sin, cos, acos, PI } = Math;
const deg = (d) => (d * PI) / 180;
const add = (a, b) => a.map((x, i) => x + b[i]);
const sub = (a, b) => a.map((x, i) => x - b[i]);
const mul = (a, k) => a.map((x) => x * k);
const mid = (a, b) => mul(add(a, b), 0.5);
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = (a) => mul(a, 1 / Math.hypot(...a));
const S = (L, phi, theta) => [L * sin(phi) * cos(theta), L * cos(phi), L * sin(phi) * sin(theta)];
const tilt = (v, a) => [v[0] * cos(a) + v[1] * sin(a), v[1] * cos(a) - v[0] * sin(a), v[2]];
const flat = (v) => [v[0], 0, v[2]];
const f1 = (x) => x.toFixed(1);

function arcPoints(c, u, w, r, n = 24) {
  const e1 = unit(u);
  const e2 = unit(sub(w, mul(e1, dot(w, e1))));
  const t = acos(Math.max(-1, Math.min(1, dot(e1, unit(w)))));
  return Array.from({ length: n + 1 }, (_, i) => add(c, add(mul(e1, r * cos((t * i) / n)), mul(e2, r * sin((t * i) / n)))));
}

function camera(pts, az, el, k) {
  const lo = [0, 1, 2].map((i) => Math.min(...pts.map((p) => p[i])));
  const hi = [0, 1, 2].map((i) => Math.max(...pts.map((p) => p[i])));
  const centre = mid(lo, hi);
  const size = Math.hypot(...sub(hi, lo)) || 1;
  const dir = [sin(deg(az)) * cos(deg(el)), sin(deg(el)), cos(deg(az)) * cos(deg(el))];
  const eye = add(centre, mul(dir, size * k));
  const f = unit(sub(centre, eye));
  const r = unit(cross(f, [0, 1, 0]));
  const u = cross(r, f);
  return (p) => {
    const d = sub(p, eye);
    const z = dot(d, f);
    return [dot(d, r) / z, dot(d, u) / z, z];
  };
}

function scene({ az = -40, el = 22, k = 3.2 } = {}) {
  const items = [];
  const pts = [];
  const s = {
    line(p, q, cls, head, trim = [0, 0]) {
      pts.push(p, q);
      items.push({ k: 0, p, q, cls, head, trim });
      return s;
    },
    path(ps, cls) {
      pts.push(...ps);
      items.push({ k: 1, ps, cls });
      return s;
    },
    arc(c, u, w, r, label) {
      s.path(arcPoints(c, u, w, r), "arc");
      return label ? s.text(arcPoints(c, u, w, r * 1.45)[12], label, "t", -8, 8) : s;
    },
    dot(p) {
      pts.push(p);
      items.push({ k: 2, p });
      return s;
    },
    node(p, name) {
      pts.push(p);
      items.push({ k: 3, p, name });
      return s;
    },
    text(p, str, cls = "t", dx = 0, dy = 0, attr = "") {
      pts.push(p);
      items.push({ k: 4, p, str, cls, dx, dy, attr });
      return s;
    },
    axes(o, len, names = ["x", "y", "z"]) {
      [[len, 0, 0], [0, len, 0], [0, 0, len]].forEach((d, i) => {
        if (names[i] !== null) {
          s.line(o, add(o, d), "ax", "ax");
          s.text(add(o, mul(d, 1.1)), names[i], "s", -6, 7);
        }
      });
      return s;
    },
    svg(w, h) {
      return render(items, camera(pts, az, el, k), pts, w, h);
    },
  };
  return s;
}

function render(items, cam, pts, w, h) {
  const pr = pts.map(cam);
  const xs = pr.map((p) => p[0]), ys = pr.map((p) => p[1]), zs = pr.map((p) => p[2]);
  const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
  const m = 30;
  const sc = Math.min((w - 2 * m) / (x1 - x0 || 1), (h - 2 * m) / (y1 - y0 || 1));
  const ox = (w - sc * (x1 - x0)) / 2, oy = (h - sc * (y1 - y0)) / 2;
  const zm = zs.reduce((a, b) => a + b, 0) / zs.length;
  const at = (p) => {
    const c = cam(p);
    return [ox + (c[0] - x0) * sc, oy + (y1 - c[1]) * sc, c[2]];
  };
  const bx = [];
  const box = (x, y) => bx.push([x, y]);
  const out = [...items].sort((a, b) => a.k - b.k).map((it) => {
    if (it.k === 0) {
      let a = at(it.p), b = at(it.q);
      const d = unit([b[0] - a[0], b[1] - a[1], 0]);
      a = [a[0] + d[0] * it.trim[0], a[1] + d[1] * it.trim[0]];
      b = [b[0] - d[0] * it.trim[1], b[1] - d[1] * it.trim[1]];
      box(a[0], a[1]);
      box(b[0], b[1]);
      const head = it.head ? ` marker-end="url(#h-${it.head})"` : "";
      return `<path class="${it.cls}" d="M${f1(a[0])},${f1(a[1])} L${f1(b[0])},${f1(b[1])}"${head}/>`;
    }
    if (it.k === 1) {
      it.ps.forEach((p) => box(...at(p)));
      return `<path class="${it.cls}" d="M${it.ps.map((p) => at(p).slice(0, 2).map(f1).join(",")).join(" L")}"/>`;
    }
    const [x, y, z] = at(it.p);
    if (it.k !== 4) {
      box(x - 24, y - 24);
      box(x + 24, y + 24);
    }
    if (it.k === 2) {
      return `<circle cx="${f1(x)}" cy="${f1(y)}" r="6" fill="#1c1c1e"/>`;
    }
    if (it.k === 3) {
      const r = Math.max(12, Math.min(22, (16 * zm) / z));
      return `<circle class="node" cx="${f1(x)}" cy="${f1(y)}" r="${f1(r)}"/><text class="t" x="${f1(x)}" y="${f1(y + 8)}" text-anchor="middle">${it.name}</text>`;
    }
    const fs = it.cls === "s" ? 20 : 24, n = it.str.replace(/<[^>]*>/g, "").length;
    box(x + it.dx, y + it.dy - fs);
    box(x + it.dx + n * fs * 0.56, y + it.dy + fs * 0.4);
    return `<text class="${it.cls}" x="${f1(x + it.dx)}" y="${f1(y + it.dy)}" ${it.attr}>${it.str}</text>`;
  });
  const lo = [0, 1].map((i) => Math.min(...bx.map((b) => b[i])) - 12);
  const hi = [0, 1].map((i) => Math.max(...bx.map((b) => b[i])) + 12);
  const vw = hi[0] - lo[0], vh = hi[1] - lo[1];
  return `<svg width="${f1(vw)}" height="${f1(vh)}" viewBox="${f1(lo[0])} ${f1(lo[1])} ${f1(vw)} ${f1(vh)}">${out.join("")}</svg>`;
}
