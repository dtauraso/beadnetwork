const HEADS = { or: ["#e08a00", 5], bl: ["#007aff", 5], gy: ["#8e8e93", 6], ax: ["#c7c7cc", 6] };

const O = [0, 0, 0], X = [1, 0, 0], Y = [0, 1, 0];
const PHI = deg(62), THETA = deg(34), ALPHA = deg(18), LEN = 2;
const VA = S(LEN, PHI, THETA);
const V = tilt(VA, ALPHA);
const LINK = S(LEN, deg(40), deg(80));
const POLE = tilt([0, 2.3, 0], ALPHA);
const A = [0.35, 1.5, 0.6];
const B = add(A, V);
const GREY = 'fill="#6e6e73"', ORANGE = 'style="fill:#c77700"', BLUE = 'style="fill:#007aff"', GREEN = 'style="fill:#2f9e44"';
const BOLD = ' font-weight="700"';
const sub_ = (s) => `<tspan baseline-shift="sub" font-size="17">${s}</tspan>`;

function aToB(s) {
  return s
    .line(O, A, "vA", "gy", [0, 18])
    .line(A, B, "va", "or", [18, 18])
    .node(A, "a")
    .node(B, "b")
    .text(mid(O, A), "A", "t", 12, 6, GREY + BOLD)
    .text(mid(A, B), "v", "t", -4, -14, ORANGE + BOLD);
}

const PICS = {
  problem: () => {
    const a = [0.35, 1.5, 0.6], b = [1.75, 1.75, 1.3];
    return scene()
      .axes(O, 2)
      .line(O, a, "vA", "gy", [0, 18])
      .line(a, b, "va", "or", [18, 18])
      .node(a, "a")
      .node(b, "b")
      .text(mid(O, a), "A", "t", 12, 6, GREY + BOLD)
      .text(mid(a, b), "v", "t", -4, -14, ORANGE + BOLD)
      .text(O, "O", "t", -30, 8)
      .text(b, "where is b?", "s", 26, 6)
      .svg(540, 400);
  },

  link: () => {
    const w = LINK;
    return scene()
      .axes(O, 2, [`x${sub_("a")}`, null, `z${sub_("a")}`])
      .line(O, [0, 2.3, 0], "pole")
      .text([0, 2.3, 0], `a's pole, y${sub_("a")}`, "s", 10, 0, GREEN)
      .line(O, w, "va", "or", [18, 0])
      .line(w, flat(w), "vA")
      .line(O, flat(w), "vA")
      .arc(O, Y, w, 1.1, "φ")
      .arc(O, X, flat(w), 0.5, "θ")
      .text(mid(O, w), "L", "t", -26, -4, ORANGE)
      .text(w, "v", "t", 8, -12, ORANGE + BOLD)
      .node(O, "a")
      .svg(420, 360);
  },

  before: () =>
    scene()
      .axes(O, 2, [`x${sub_("a")}`, null, `z${sub_("a")}`])
      .line(O, [0, 2.3, 0], "pole")
      .text([0, 2.3, 0], `a's pole, y${sub_("a")}`, "s", 10, 0, GREEN)
      .line(O, LINK, "va", "or", [18, 0])
      .text(LINK, `v${sub_("a")}`, "t", 6, -14, ORANGE + BOLD)
      .node(O, "a")
      .svg(280, 380),

  after: () =>
    scene()
      .axes(O, 2, ["x", "y", "z"])
      .line(O, POLE, "pole")
      .text(POLE, `a's pole, y${sub_("a")}`, "s", 10, 0, GREEN)
      .arc(O, Y, POLE, 1.2, "α")
      .line(O, tilt(LINK, ALPHA), "va", "or", [18, 0])
      .arc(O, POLE, tilt(LINK, ALPHA), 0.8, "φ")
      .text(tilt(LINK, ALPHA), "v", "t", 8, -12, ORANGE + BOLD)
      .node(O, "a")
      .svg(280, 380),

  sum: () =>
    aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(B, "B = A + v", "t", -10, 62, BLUE + BOLD)
      .text(O, "O", "t", -30, 8)
      .svg(540, 400),

  save: () =>
    scene()
      .axes(O, 2)
      .line(O, B, "vB", "bl", [0, 18])
      .line(B, flat(B), "vA")
      .line(O, flat(B), "vA")
      .arc(O, Y, B, 0.75).text(arcPoints(O, Y, B, 0.75)[0], `φ${sub_("b")}`, "t", -44, 30)
      .arc(O, X, flat(B), 1.7, `θ${sub_("b")}`)
      .text(mid(O, B), "|B|", "t", -20, -16, BLUE)
      .node(B, "b")
      .svg(420, 360),

  draw: () =>
    aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), "B", "t", -30, -16, BLUE + BOLD)
      .dot([-0.2, -0.9, 1.0])
      .text([-0.2, -0.9, 1.0], "screen origin", "s", 14, 22)
      .line([-0.2, -0.9, 1.0], O, "vA", "gy", [6, 6])
      .dot(O)
      .text(O, `<tspan font-weight="700">C</tspan>`, "t", -30, 8)
      .text(A, `D${sub_("a")} = C + A`, "t", -34, -32, BOLD)
      .text(B, `D${sub_("b")} = C + B`, "t", -64, -30, BOLD)
      .svg(540, 400),

  next: () => {
    const ab = deg(-25);
    const bPole = add(B, tilt([0, 1.8, 0], ab));
    const c = add(B, tilt(S(1.3, deg(60), deg(10)), ab));
    return aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), `<tspan font-weight="700">B</tspan>, the <tspan font-weight="700">A</tspan> of b→c`, "t", 30, 64, BLUE)
      .line(B, add(B, [0, 1.8, 0]), "ax").text(add(B, [0, 1.8, 0]), "global y", "s", -30, -8).line(B, bPole, "pole").path(arcPoints(B, Y, tilt(Y, ab), 1.25), "arc").text(arcPoints(B, Y, tilt(Y, ab), 1.5)[12], `α${sub_("b")}`, "t", -2, 4)
      .text(bPole, `b's pole, y${sub_("b")}`, "s", -120, 0, GREEN)
      .line(B, c, "va", "or", [18, 18]).path(arcPoints(B, tilt(Y, ab), sub(c, B), 0.5), "va").text(arcPoints(B, tilt(Y, ab), sub(c, B), 0.85)[8], "φ", "t", 0, 4, ORANGE)
      .text(mid(B, c), "b→c", "t", 16, 14, ORANGE)
      .node(c, "c")
      .text(O, "O", "t", -30, 8)
      .svg(540, 400);
  },
};

const G2 = 'style="fill:#8e8e93"';
const tr2 = (x1, y1, x2, y2, cls, hd, t = 22) => {
  const d = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / d, uy = (y2 - y1) / d;
  return l2(x1 + ux * t, y1 + uy * t, x2 - ux * t, y2 - uy * t, cls, hd);
};
const n2 = (x, y, name, cls = "node") => `<circle class="${cls}" cx="${x}" cy="${y}" r="18"/>` + t2(x, y + 8, name, "t", MID + (cls === "ghost" ? " " + G2 : ""));

Object.assign(PICS, {
  drift1: () => svg2(500, 210, [l2(30, 120, 470, 120, "ax"),
    ...[0, 1, 2, 3, 4].map((i) => l2(30 + 110 * i, 112, 30 + 110 * i, 128, "arc") + t2(30 + 110 * i, 160, i, "s", MID)),
    n2(250, 70, "b", "ghost"), t2(250, 34, "2", "s", MID + " " + G2), n2(291, 120, "b"), t2(330, 90, "2.37", "t", BLUE + BOLD),
    t2(30, 200, `r${sub_("b")}, in steps`, "s")].join("")),
  drift2: () => svg2(500, 240, [n2(90, 200, "a"), tr2(90, 200, 380, 110, "va", "or"), n2(380, 110, "b"),
    t2(222, 136, `v${sub_("1")}`, "t", BOLD + " " + ORANGE)].join("")),
  drift2b: () => svg2(500, 240, [n2(90, 200, "a"), n2(380, 150, "b", "ghost"), t2(420, 158, "1", "s", G2),
    tr2(380, 150, 400, 40, "vA"), t2(410, 104, "✗", "t", G2), tr2(90, 200, 400, 40, "va", "or"), n2(400, 40, "b"),
    t2(222, 100, `v${sub_("2")}`, "t", BOLD + " " + ORANGE)].join("")),
  drift2c: () => svg2(500, 240, [[180, 160, "ε"], [300, 110, "2ε"], [420, 60, "3ε"]].map(([x, y, e], i) =>
    tr2(i ? x - 120 : 60, i ? y + 50 : 210, x, y, "vA", "gy") + n2(x, y, "b", "ghost") + t2(x, y + 46, e, "t", MID + " " + ORANGE))
    .join("") + n2(60, 210, "a") + t2(470, 230, "✗", "t", G2)),
  drift3: () => svg2(560, 220, [t2(10, 46, "(Φ, Θ)", "t", BOLD), t2(10, 186, `(t${sub_("φ")} − Φ, Θ + t${sub_("θ")}/2)`, "t", G2),
    tr2(110, 50, 440, 110, "vB", "bl", 6), tr2(250, 176, 440, 110, "vA", "gy", 6), n2(462, 110, "b"),
    t2(462, 160, "one point", "s", MID)].join("")),
  drift4: () => svg2(520, 160, [[60, "a"], [260, "b"], [460, "c"]].map(([x, n]) => n2(x, 60, n)).join("") +
    [160, 360].map((x) => tr2(x - 100, 60, x + 100, 60, "va", "or") + t2(x, 110, "+ ε, once", "t", MID + " " + ORANGE)).join("") +
    t2(260, 150, "ε ≈ 10⁻¹⁵ of a step", "s", MID)),
});

function head([name, [fill, size]]) {
  return `<marker id="h-${name}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="${size}" markerHeight="${size}" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${fill}"/></marker>`;
}

function drawPics() {
  const defs = Object.entries(HEADS).map(head).join("");
  document.body.insertAdjacentHTML("afterbegin", `<svg width="0" height="0" style="position:absolute"><defs>${defs}</defs></svg>`);
  for (const d of document.querySelectorAll("[data-pic]")) {
    const pic = PICS[d.dataset.pic];
    if (!pic) {
      throw new Error(`math-pics: no picture named ${d.dataset.pic}`);
    }
    d.insertAdjacentHTML("afterbegin", pic());
  }
}


