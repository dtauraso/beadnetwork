const svg2 = (w, h, body) => `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg>`;
const t2 = (x, y, str, cls = "t", attr = "") => `<text class="${cls}" x="${f1(x)}" y="${f1(y)}" ${attr}>${str}</text>`;
const l2 = (x1, y1, x2, y2, cls, head) =>
  `<path class="${cls}" d="M${f1(x1)},${f1(y1)} L${f1(x2)},${f1(y2)}"${head ? ` marker-end="url(#h-${head})"` : ""}/>`;
const p2 = (pts, cls) => `<path class="${cls}" d="M${pts.map((p) => p.map(f1).join(",")).join(" L")}"/>`;
const at2 = (cx, cy, r, t) => [cx + r * cos(t), cy - r * sin(t)];
const arc2 = (cx, cy, r, a, b, n = 40) => Array.from({ length: n + 1 }, (_, i) => at2(cx, cy, r, a + ((b - a) * i) / n));
const MID = 'text-anchor="middle"';
const rotY = (v, b) => [v[0] * cos(b) - v[2] * sin(b), v[1], v[0] * sin(b) + v[2] * cos(b)];
const lean = (t0, t1, r, u) =>
  Array.from({ length: 49 }, (_, i) => mul(add(mul(u, sin(t0 + ((t1 - t0) * i) / 48)), mul(Y, cos(t0 + ((t1 - t0) * i) / 48))), r));
const ruler = () => svg2(400, 132, [l2(30, 50, 334, 50, "vA"), ...[0, 1, 2].map((i) => l2(30 + 100 * i, 40, 30 + 100 * i, 60, "arc") + t2(80 + 100 * i, 34, `c${sub_("r")}`, "s", MID + GREY)), `<circle cx="30" cy="50" r="5" fill="#1c1c1e"/>`, `<circle class="node" cx="352" cy="50" r="18"/>`, t2(352, 58, "a", "t", MID), t2(30, 84, "O", "s", MID), p2([[30, 92], [30, 100], [330, 100], [330, 92]], "arc"), t2(180, 120, `r${sub_("a")} = 3 steps · c${sub_("r")} = one step's length`, "s", MID)].join(""));

function ring(cx, cy, n, mark, label, count) {
  const r = 92;
  const ticks = Array.from({ length: n }, (_, i) => {
    const t = PI / 2 - (2 * PI * i) / n;
    return l2(...at2(cx, cy, r - 7, t), ...at2(cx, cy, r + 7, t), "arc");
  });
  const m = PI / 2 - (2 * PI * mark) / n;
  return [p2(arc2(cx, cy, r, 0, 2 * PI, 72), "ax"), ...ticks, l2(cx, cy, ...at2(cx, cy, r - 10, m), "va", "or"),
    p2(arc2(cx, cy, 34, PI / 2, m, 12), "arc"), t2(cx - 70, cy + 44, count, "s", ORANGE),
    t2(cx, cy + r + 40, label, "s", MID)].join("");
}

function grid(title, cols, rows) {
  const lw = 200, cw = 150, rh = 46, w = lw + cw * cols.length, h = rh * (rows.length + 1) + 28;
  const tl = title.split("\n"), out = [...tl.map((s, i) => t2(4, 30 - 11 * (tl.length - 1) + 22 * i, s, "s", BOLD)), ...cols.map((c, i) => t2(lw + cw * i + cw / 2, 30, c, "s", MID + BOLD))];
  rows.forEach(([name, cells], j) => {
    const y = rh * (j + 1) + 30;
    out.push(l2(0, y - 30, w, y - 30, "ax"), t2(4, y, name, "s"));
    cells.forEach((c, i) => out.push(t2(lw + cw * i + cw / 2, y, c.replace(/^!/, ""), "t", MID + (c[0] === "!" ? ORANGE + BOLD : ""))));
  });
  return svg2(w, h, out.join(""));
}

Object.assign(PICS, {
  key: () => {
    const rows = [["vA", "gy", "<tspan font-weight=\"700\">A</tspan>  a's position, from O"],
      ["va", "or", "<tspan font-weight=\"700\">v</tspan>  the link's arrow, from a to b"],
      ["vB", "bl", "<tspan font-weight=\"700\">B</tspan>  b's position, from O"],
      ["pole", "", `y${sub_("a")}  a's pole`],
      ["ax", "ax", `x, y, z  global axes · x${sub_("a")}, y${sub_("a")}, z${sub_("a")}  a's axes`]];
    const out = rows.map(([cls, head, str], i) => l2(10, 30 + 46 * i, 90, 30 + 46 * i, cls, head) + t2(110, 37 + 46 * i, str, "s"));
    out.push(t2(10, 272, "<tspan font-weight=\"700\">bold</tspan> is an arrow,  <tspan font-style=\"italic\">italic</tspan> is a number", "s"));
    out.push(p2([[22, 300], [12, 300], [12, 400], [22, 400]], "arc"), p2([[58, 300], [68, 300], [68, 400], [58, 400]], "arc"));
    ["x", "y", "z"].forEach((c, i) => out.push(t2(40, 326 + 32 * i, c, "s", MID)));
    out.push(t2(90, 358, "an arrow's three parts: x at the top, then y, then z", "s"));
    return svg2(620, 412, out.join(""));
  },

  frames: () => {
    const xa = add(A, tilt([1.1, 0, 0], ALPHA)), ya = add(A, tilt([0, 1.3, 0], ALPHA)), za = add(A, [0, 0, 1.1]);
    return scene()
      .axes(O, 2)
      .text(O, "O", "t", -30, 8)
      .line(A, xa, "ax", "ax").text(xa, `x${sub_("a")}`, "s", 6, 6)
      .line(A, za, "ax", "ax").text(za, `z${sub_("a")}`, "s", -10, 24)
      .line(A, ya, "pole").text(ya, `a's pole, y${sub_("a")}`, "s", 10, 0, GREEN)
      .node(A, "a")
      .svg(540, 400);
  },

  polar: () =>
    scene()
      .axes(O, 2)
      .line(O, A, "vA", "gy", [0, 18])
      .line(A, flat(A), "vA").line(O, flat(A), "vA")
      .arc(O, Y, A, 0.8).text(arcPoints(O, Y, A, 0.8)[0], `φ${sub_("a")}`, "t", 8, -14)
      .arc(O, X, flat(A), 1.0, `θ${sub_("a")}`)
      .text(mid(O, A), "A", "t", -34, 34, GREY + BOLD)
      .text(mid(A, flat(A)), "y part", "s", 10, 6)
      .node(A, "a")
      .text(O, "O", "t", -30, 8)
      .svg(420, 360) + ruler(),

  ticks: () =>
    svg2(720, 300, ring(130, 130, 24, 3, "s = 2 · 24 steps a turn", "Δφ = 3") + ring(590, 130, 12, 1, "s = 1 · 12 steps a turn", "Δφ = 1") +
      l2(250, 130, 470, 130, "vA", "gy") + t2(360, 112, "editor's s is 1", "s", MID) + t2(360, 166, "3 × 1 ÷ 2 = 1.5 → 1", "s", MID)),

  parts: () => {
    const w = VA, px = [w[0], 0, 0], pxz = [w[0], 0, w[2]];
    return scene()
      .axes(O, 3.3, [`x${sub_("a")}`, null, `z${sub_("a")}`])
      .line(O, [0, 2.3, 0], "pole").text([0, 2.3, 0], `y${sub_("a")}`, "s", 10, 0, GREEN)
      .line(O, w, "va", "or", [18, 0])
      .line(O, px, "vB").line(px, pxz, "vB").line(pxz, w, "vB")
      .text(px, `x${sub_("a")} part`, "s", -40, 30, BLUE)
      .text(mid(px, pxz), `z${sub_("a")} part`, "s", 14, 20, BLUE)
      .text(mid(pxz, w), `y${sub_("a")} part`, "s", 12, 6, BLUE)
      .text(w, `v${sub_("a")}`, "t", 8, -12, ORANGE + BOLD)
      .node(O, "a").svg(420, 360);
  },

  flip: () => {
    const v = S(LEN, deg(60), deg(40)), m = [v[0], v[1], -v[2]], fr = Math.hypot(v[0], v[2]);
    const floor = Array.from({ length: 73 }, (_, i) => [fr * cos((2 * PI * i) / 72), 0, fr * sin((2 * PI * i) / 72)]);
    return scene({ el: 42 })
      .axes(O, 2.7, [`x${sub_("a")}`, `y${sub_("a")}`, `z${sub_("a")}`])
      .line(O, [0, 0, -2], "ax").text([0, 0, -2], `−z${sub_("a")}`, "s", -44, -4).path(floor, "ax")
      .line(flat(v), [v[0], 0, 0], "vA").line(flat(m), [v[0], 0, 0], "vA").line(flat(v), [0, 0, v[2]], "vA").line(flat(m), [0, 0, -v[2]], "vA")
      .line(O, v, "vA", "gy", [18, 0]).line(O, m, "va", "or", [18, 0])
      .line(v, flat(v), "vA").line(m, flat(m), "vA").line(O, flat(v), "vA").line(O, flat(m), "vA")
      .path(arcPoints(O, X, flat(v), fr), "arc").path(arcPoints(O, X, flat(m), fr), "va").text(arcPoints(O, X, flat(v), fr * 1.2)[12], "θ", "t", -4, 8).text(arcPoints(O, X, flat(m), fr * 1.2)[12], "−θ", "t", -4, 0, ORANGE)
      .text(v, "z part as built", "s", 24, 84).text(m, "z part flipped", "s", 8, -10, ORANGE)
      .node(O, "a")
      .svg(420, 360);
  },

  turn1: () => {
    const b = deg(50), r = rotY(LINK, b);
    return scene()
      .axes(O, 2, ["x", null, "z"])
      .line(O, [0, 2.3, 0], "pole").text([0, 2.3, 0], `y = y${sub_("a")}`, "s", 10, 0, GREEN)
      .line(O, LINK, "vA", "gy", [18, 0]).line(O, r, "va", "or", [18, 0])
      .line(O, flat(LINK), "vA").line(O, flat(r), "vA")
      .arc(O, X, flat(LINK), 0.6, "θ").arc(O, flat(LINK), flat(r), 1.2, "β")
      .text(LINK, `v${sub_("a")}`, "t", 6, -14, GREY + BOLD)
      .text(r, "turned by β", "s", -120, -14, ORANGE)
      .node(O, "a")
      .svg(280, 380);
  },
});

function caseLean(phi, theta, label) {
  const al = deg(25), pole = tilt([0, 2.3, 0], al), v = tilt(S(LEN, phi, theta), al);
  const s = scene()
    .axes(O, 2, ["x", "y", "z"])
    .line(O, pole, "pole")
    .line(O, v, "va", "or", [18, 0])
    .arc(O, Y, pole, 1.5, "α")
    .node(O, "a");
  return (label ? s.arc(O, Y, v, 0.9, label) : s).svg(280, 340);
}

Object.assign(PICS, {
  case0: () => caseLean(0, 0, null),
  case1: () => caseLean(deg(40), 0, "φ + α"),
  case2: () => caseLean(deg(40), PI, "φ − α"),

  wrap: () => {
    const cx = 220, cy = 190, r = 110;
    return svg2(470, 410, [l2(cx, cy, cx + 160, cy, "ax", "ax"), t2(cx + 168, cy + 7, "x", "s"),
      l2(cx, cy, cx, cy - 160, "ax", "ax"), t2(cx - 6, cy - 168, "z", "s"),
      l2(cx, cy, ...at2(cx, cy, r - 6, -PI / 2), "vB", "bl"), `<circle cx="${cx}" cy="${cy + r}" r="6" fill="#1c1c1e"/>`,
      p2(arc2(cx, cy, 52, 0, -PI / 2, 20), "arc"), t2(cx + 52, cy + 62, "atan2: −π/2", "s"),
      p2(arc2(cx, cy, 140, 0, 1.5 * PI, 60), "vA"), t2(cx - 216, cy - 150, "+ 2π → 3π/2", "s", GREY),
      t2(cx, cy + r + 80, `Θ${sub_("b")} = t${sub_("θ")} · (3π/2) / 2π`, "t", MID)].join(""));
  },

  twoways: () => {
    const u = unit(flat(B)), pb = acos(B[1] / Math.hypot(...B));
    const one = lean(0, pb, 0.9, u), two = lean(0, pb - 2 * PI, 0.6, u);
    return scene()
      .axes(O, 2)
      .line(O, B, "vB", "bl", [0, 18])
      .path(one, "arc").path(two, "vA")
      .text(one[24], `φ${sub_("b")}, facing θ${sub_("b")}`, "s", -150, -6)
      .text(two[24], `2π − φ${sub_("b")}, facing θ${sub_("b")} + π`, "s", -260, 40, GREY)
      .node(B, "b")
      .text(O, "O", "t", -30, 8)
      .svg(540, 400);
  },

  pole: () => {
    const bp = [0, 1.8, 0];
    const ringPts = Array.from({ length: 49 }, (_, i) => [0.7 * cos((2 * PI * i) / 48), 1.8, 0.7 * sin((2 * PI * i) / 48)]);
    return scene()
      .axes(O, 2.8)
      .path(ringPts, "vA")
      .text(ringPts[24], "every θ", "s", -90, 6, GREY)
      .node(bp, "b")
      .text(bp, "b keeps its θ from before", "s", 84, 6)
      .dot(O)
      .text(O, "B = O: r, Φ, Θ = 0", "s", -200, 34)
      .svg(420, 360);
  },

  copies: () =>
    [["a→b changes", [["b's saved polar", "b₀", "b₁"], ["a→b's copy of b", "b₀", "b₁"], ["b→c's copy of b", "b₀", "b₁"], ["c", "b₀ + w", "b₁ + w"]]],
      ["then b→c changes", [["b's saved polar", "b₁", "b₁"], ["a→b's copy of b", "b₁", "b₁"], ["b→c's copy of b", "b₁", "b₁"], ["c", "b₁ + w", "b₁ + w′"]]],
      ["leave the step,\nthen open it again", [["b's saved polar", "b₁", "b₁"], ["a→b's copy of b", "b₁", "b₁"], ["b→c's copy of b", "b₁", "b₁"], ["c", "b₁ + w′", "b₁ + w′"]]]]
      .map(([t, rows]) => grid(t, ["before", "after"], rows.map(([n, ...c]) => [n, c]))).join(""),

  follow: () => {
    const a = add(A, [0, 1.2, 0]), v0 = S(2.2, deg(70), deg(30)), v1 = S(2.2, deg(35), deg(85));
    const b0 = add(a, v0), b1 = add(a, v1), w = S(1.3, deg(50), deg(20));
    const c0 = add(b0, w), c1 = add(b1, w), ya = add(a, [0, 2.4, 0]), fl = add(a, [0, -1.3, 0]), xa = add(fl, [2.6, 0, 0]);
    const f0 = add(fl, flat(v0)), f1 = add(fl, flat(v1));
    return scene()
      .axes(O, 2)
      .line(a, ya, "pole").text(ya, `y${sub_("a")}`, "s", 10, 0, GREEN)
      .line(a, fl, "pole").line(fl, xa, "ax").text(xa, `x${sub_("a")}`, "s", 8, 4)
      .line(b0, f0, "vA").line(fl, f0, "vA").line(b1, f1, "vA").line(fl, f1, "vA")
      .path(arcPoints(a, Y, v0, 1.3), "arc").text(arcPoints(a, Y, v0, 1.6)[19], `φ${sub_("0")}`, "t", 12, 0, GREY)
      .path(arcPoints(a, Y, v1, 0.75), "arc").text(arcPoints(a, Y, v1, 1.0)[12], `φ${sub_("1")}`, "t", 0, 6, ORANGE)
      .path(arcPoints(fl, X, flat(v0), 1.6), "arc").text(arcPoints(fl, X, flat(v0), 1.25)[12], `θ${sub_("0")}`, "t", 0, 6, GREY)
      .path(arcPoints(fl, X, flat(v1), 1.0), "arc").text(arcPoints(fl, X, flat(v1), 0.6)[14], `θ${sub_("1")}`, "t", 0, 6, ORANGE)
      .line(a, b0, "vA", "", [18, 18]).line(b0, c0, "vA", "", [18, 18])
      .line(a, b1, "va", "or", [18, 18]).line(b1, c1, "va", "or", [18, 18])
      .node(a, "a").node(b0, "b", "ghost").node(c0, "c", "ghost").node(b1, "b").node(c1, "c")
      .text(b0, "b₀, before", "s", 26, 6, GREY)
      .text(c0, "c before", "s", 26, 6, GREY)
      .text(b1, "b₁, now", "s", 26, 6)
      .text(c1, "c = b₁ + w", "s", 26, 6)
      .text(mid(b1, c1), "w", "t", 14, 14, ORANGE)
      .text(O, "O", "t", -30, 8)
      .svg(540, 400);
  },
});

drawPics();
