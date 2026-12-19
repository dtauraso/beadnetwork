const HEADS = { or: ["#e08a00", 5], bl: ["#007aff", 5], gy: ["#8e8e93", 6], ax: ["#c7c7cc", 6] };

const O = [0, 0, 0], X = [1, 0, 0], Y = [0, 1, 0];
const PHI = deg(40), THETA = deg(35), ALPHA = deg(30), LEN = 2;
const VA = S(LEN, PHI, THETA);
const V = tilt(VA, ALPHA);
const POLE = tilt([0, 2.6, 0], ALPHA);
const A = [0.2, 2.0, -2.0];
const B = add(A, V);
const GREY = 'fill="#6e6e73"', ORANGE = 'style="fill:#c77700"', BLUE = 'style="fill:#007aff"', GREEN = 'style="fill:#2f9e44"';
const sub_ = (s) => `<tspan baseline-shift="sub" font-size="17">${s}</tspan>`;

function aToB(s) {
  return s
    .line(O, A, "vA", "gy", [0, 18])
    .line(A, B, "va", "or", [18, 18])
    .node(A, "a")
    .node(B, "b")
    .text(mid(O, A), "A", "t", -30, 8, GREY)
    .text(mid(A, B), "v", "t", 4, 26, ORANGE);
}

const PICS = {
  problem: () =>
    aToB(scene().axes(O, 1.5))
      .text(O, "scene origin", "s", -120, 6)
      .text(B, "where is b?", "s", 26, 6)
      .svg(900, 420),

  side: () =>
    scene()
      .axes(O, 2, ["x", null, "z"])
      .line(O, [0, 2.6, 0], "pole")
      .text([0, 2.6, 0], "a's pole", "s", 10, 0, GREEN)
      .line(O, VA, "va", "or", [18, 0])
      .arc(O, Y, VA, 0.9, "φ")
      .text(mid(O, VA), "L", "t", 12, 10, ORANGE)
      .node(O, "a")
      .svg(440, 380),

  above: () =>
    scene({ el: 34 })
      .axes(O, 2, ["x", null, "z"])
      .line(O, [0, 2.2, 0], "pole")
      .text([0, 2.2, 0], "a's pole", "s", 10, 0, GREEN)
      .line(O, VA, "va", "or", [18, 0])
      .line(VA, flat(VA), "vA")
      .line(O, flat(VA), "vA")
      .arc(O, X, flat(VA), 1, "θ")
      .node(O, "a")
      .svg(440, 380),

  before: () =>
    scene()
      .axes(O, 2, ["x", null, "z"])
      .line(O, [0, 2.6, 0], "pole")
      .text([0, 2.6, 0], "a's pole = y", "s", 10, 0, GREEN)
      .line(O, VA, "va", "or", [18, 0])
      .text(VA, `v${sub_("a")}`, "t", 8, 20, ORANGE)
      .node(O, "a")
      .svg(440, 380),

  after: () =>
    scene()
      .axes(O, 2, ["x", "scene y", "z"])
      .line(O, POLE, "pole")
      .text(POLE, "a's pole", "s", 10, 0, GREEN)
      .arc(O, Y, POLE, 1.2, "α")
      .line(O, V, "va", "or", [18, 0])
      .arc(O, POLE, V, 0.8, "φ")
      .text(V, "v", "t", 8, 20, ORANGE)
      .node(O, "a")
      .svg(440, 380),

  sum: () =>
    aToB(scene().axes(O, 1.5))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), "B = A + v", "t", 18, 4, BLUE)
      .text(O, "scene origin", "s", -120, 6)
      .svg(900, 400),

  save: () =>
    scene()
      .axes(O, 2.4)
      .line(O, B, "vB", "bl", [0, 18])
      .line(B, flat(B), "vA")
      .line(O, flat(B), "vA")
      .arc(O, Y, B, 1.6).text(arcPoints(O, Y, B, 1.6)[0], `φ${sub_("b")}`, "t", -40, 18)
      .arc(O, X, flat(B), 1.4, `θ${sub_("b")}`)
      .text(mid(O, B), "|B|", "t", 14, 0, BLUE)
      .node(B, "b")
      .svg(700, 380),

  draw: () =>
    aToB(scene().axes(O, 1.5))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), "B", "t", 12, 24, BLUE)
      .dot([-2, -1.4, 0.6])
      .text([-2, -1.4, 0.6], "screen origin", "s", -40, 30)
      .line([-2, -1.4, 0.6], O, "vA", "gy", [6, 6])
      .dot(O)
      .text(O, "C, the scene origin", "t", -205, 6)
      .text(A, `D${sub_("a")} = C + A`, "t", -132, 8)
      .text(B, `D${sub_("b")} = C + B`, "t", 26, 6)
      .svg(900, 420),

  next: () => {
    const ab = deg(-25);
    const bPole = add(B, tilt([0, 1.8, 0], ab));
    const c = add(B, tilt(S(1.8, deg(70), deg(10)), ab));
    return aToB(scene().axes(O, 1.5))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), "B, the A of b→c", "t", 18, 4, BLUE)
      .line(B, bPole, "pole")
      .text(bPole, "b's pole", "s", 10, 0, GREEN)
      .line(B, c, "va", "or", [18, 18])
      .text(mid(B, c), "b→c", "t", 16, 14, ORANGE)
      .node(c, "c")
      .text(O, "scene origin", "s", -120, 6)
      .svg(900, 420);
  },
};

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

drawPics();
